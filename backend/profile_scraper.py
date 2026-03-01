from playwright.sync_api import sync_playwright
import time
import json
import os
import sys
import re

SESSION_DIR = os.path.join(os.path.dirname(__file__), "browser_session")
OUTPUT_FILE = os.path.join(os.path.dirname(__file__), "profile.json")

DETAIL_PAGES = {
    "experience": "details/experience/",
    "education": "details/education/",
    "certifications": "details/certifications/",
    "projects": "details/projects/",
    "skills": "details/skills/",
    "languages": "details/languages/",
    "volunteering": "details/volunteering-experiences/",
}

# Lines that signal the start of footer/sidebar junk
FOOTER_MARKERS = [
    "plus de profils pour vous",
    "more profiles for you",
    "people you may know",
    "à propos",
    "accessibilité",
    "talent solutions",
    "linkedin corporation",
    "directives de la communauté",
    "choisir une langue",
    "marketing solutions",
    "conditions générales",
    "des questions ?",
    "transparence des recommandations",
    "gérez votre compte",
    "centre de sécurité",
]

# Lines to always skip
NOISE_LINES = [
    "se connecter", "suivre", "show all", "see all", "voir plus",
    "afficher tout", "…see more", "…more", "… more", "… plus",
    "show credential", "voir le certificat", "afficher le diplôme",
    "afficher le diplôme", "j'aime", "commenter", "republier", "envoyer",
    "afficher la traduction", "activez pour voir", "chargé:",
    "temps restant", "vitesse de lecture", "activer le sous-titrage",
    "activer le plein écran", "activer",
]


def is_noise(line):
    low = line.strip().lower()
    if not low:
        return True
    for n in NOISE_LINES:
        if low == n:
            return True
    # Skip image filenames
    if re.match(r'^.*\.(png|jpg|jpeg|pdf|gif|svg|webp)$', low, re.IGNORECASE):
        return True
    # Skip "Afficher les X médias"
    if "afficher les" in low and "média" in low:
        return True
    # Skip "Autres contributeurs"
    if low == "autres contributeurs":
        return True
    return False


def strip_footer(lines):
    """Cut off everything starting from footer markers."""
    clean = []
    for line in lines:
        low = line.strip().lower()
        if any(marker in low for marker in FOOTER_MARKERS):
            break
        clean.append(line)
    return clean


def scroll_to_bottom(page, rounds=12):
    for _ in range(rounds):
        page.evaluate("window.scrollBy(0, 1000)")
        time.sleep(0.5)
    page.evaluate("window.scrollTo(0, 0)")
    time.sleep(0.5)


# ── TOPCARD ──────────────────────────────────────────────────────────────

def scrape_topcard(page):
    section = page.query_selector('section[componentkey*="Topcard"]')
    if not section:
        return {"name": "N/A", "headline": "N/A", "location": "N/A"}

    text = section.inner_text().strip()
    lines = [l.strip() for l in text.splitlines() if l.strip()]

    name = lines[0] if lines else "N/A"
    skip = ["connect", "follower", "contact", "message", "more", "open to", "· 1", "· 2", "· 3"]

    headline = "N/A"
    location = "N/A"
    found_headline = False
    for line in lines[1:]:
        low = line.lower()
        if line.startswith("·") or any(kw in low for kw in skip):
            continue
        if not found_headline:
            headline = line
            found_headline = True
        else:
            location = line
            break

    return {"name": name, "headline": headline, "location": location}


# ── ABOUT ────────────────────────────────────────────────────────────────

def scrape_about(page):
    section = page.query_selector('section[componentkey*="About"]')
    if not section:
        return None

    see_more = section.query_selector('button:has-text("more"), button:has-text("plus")')
    if see_more:
        try:
            see_more.click()
            time.sleep(0.5)
        except Exception:
            pass

    text = section.inner_text().strip()
    lines = text.splitlines()
    clean = []
    for l in lines:
        low = l.strip().lower()
        if low == "about" or low == "à propos":
            continue
        if "… more" in low or "…see more" in low or "… plus" in low:
            continue
        if low == "top skills":
            break
        clean.append(l)

    return "\n".join(clean).strip()


# ── ACTIVITY / POSTS ─────────────────────────────────────────────────────

def scrape_activity_page(page, profile_url):
    url = profile_url.rstrip("/") + "/recent-activity/all/"
    print(f"  activity: navigating to {url}")
    page.goto(url)
    page.wait_for_load_state("domcontentloaded", timeout=60000)
    time.sleep(2)
    scroll_to_bottom(page, rounds=8)

    # Click all "… plus" / "see more" buttons to expand posts
    expand_buttons = page.query_selector_all('button:has-text("plus"), button:has-text("more")')
    for btn in expand_buttons:
        try:
            btn.scroll_into_view_if_needed()
            btn.click()
            time.sleep(0.3)
        except Exception:
            pass

    posts = []
    # Each post is in an element with data-urn containing "activity"
    post_els = page.query_selector_all('[data-urn*="activity"]')
    if not post_els:
        post_els = page.query_selector_all('[class*="feed-shared-update"]')

    for el in post_els:
        raw = el.inner_text().strip()
        post = parse_post(raw)
        if post:
            posts.append(post)

    print(f"  activity: found {len(posts)} posts")
    return posts


def parse_post(raw_text):
    """Parse a raw post text block into a structured dict."""
    lines = raw_text.splitlines()
    clean_lines = []
    for l in lines:
        stripped = l.strip()
        low = stripped.lower()
        # Skip UI noise
        if is_noise(stripped):
            continue
        if low.startswith("post du fil"):
            continue
        if re.match(r'^\d+ commentaire', low) or re.match(r'^\d+ republication', low):
            continue
        if re.match(r'^\d+$', stripped) and len(stripped) <= 5:
            continue
        if low.startswith("il y a") or low.startswith("visible de tous"):
            continue
        if "hashtag" in low and low.startswith("hashtag"):
            continue
        if re.match(r'^\d+x$', low):
            continue
        clean_lines.append(stripped)

    if not clean_lines:
        return None

    # Detect if it's a repost: "X a republié ceci"
    is_repost = False
    author = ""
    for i, line in enumerate(clean_lines):
        if "a republié ceci" in line or "reposted this" in line:
            is_repost = True
            author = line.split(" a republié")[0].split(" reposted")[0].strip()
            break

    # Get main content: skip repeated author names/headlines
    content_lines = []
    seen_texts = set()
    for line in clean_lines:
        low = line.lower()
        if "a republié ceci" in low or "reposted this" in low:
            continue
        # Skip duplicate lines (LinkedIn repeats author name/headline)
        if line in seen_texts:
            continue
        seen_texts.add(line)
        # Skip time indicators
        if re.match(r'^\d+ (sem|mois|an|jour|heure|min|sec)', low):
            continue
        content_lines.append(line)

    content = "\n".join(content_lines).strip()
    if len(content) < 10:
        return None

    return {
        "type": "repost" if is_repost else "original",
        "content": content,
    }


# ── DETAIL PAGES (Experience, Education, etc.) ───────────────────────────

def scrape_detail_page(page, profile_url, detail_path, field_name):
    url = profile_url.rstrip("/") + "/" + detail_path
    print(f"  {field_name}: navigating to {url}")
    page.goto(url)
    page.wait_for_load_state("domcontentloaded", timeout=60000)
    time.sleep(2)
    scroll_to_bottom(page, rounds=6)

    # Only scrape from <main> to avoid sidebar junk
    main = page.query_selector("main")
    if not main:
        print(f"  {field_name}: no main content")
        return []

    text = main.inner_text().strip()
    lines = text.splitlines()

    # Strip footer/sidebar junk
    lines = strip_footer(lines)

    # Remove section heading
    headings = ["expérience", "experience", "formation", "education",
                "licences et certifications", "licenses & certifications",
                "projets", "projects", "compétences", "skills",
                "langues", "languages", "bénévolat", "volunteering"]
    if lines and lines[0].strip().lower() in headings:
        lines = lines[1:]

    # Filter noise lines
    lines = [l for l in lines if not is_noise(l.strip())]

    # Group lines into items by blank-line boundaries
    items = []
    current = []
    for line in lines:
        stripped = line.strip()
        if stripped == "":
            if current:
                items.append("\n".join(current).strip())
                current = []
        else:
            current.append(stripped)
    if current:
        items.append("\n".join(current).strip())

    # Filter out any remaining junk items
    items = [i for i in items if len(i) > 2 and not any(m in i.lower() for m in FOOTER_MARKERS)]

    print(f"  {field_name}: found {len(items)} items")
    return items


# ── MAIN FLOW ────────────────────────────────────────────────────────────

def scrape_profile(page, profile_url):
    if not profile_url.endswith("/"):
        profile_url += "/"

    print(f"Navigating to {profile_url}")
    page.goto(profile_url)
    page.wait_for_load_state("domcontentloaded", timeout=30000)
    time.sleep(2)
    scroll_to_bottom(page)

    profile = {"url": profile_url}

    print("Scraping main page...")
    profile["topcard"] = scrape_topcard(page)
    print(f"  topcard: {profile['topcard']['name']}")

    profile["about"] = scrape_about(page)
    print(f"  about: {(profile['about'] or 'N/A')[:60]}...")

    # Activity/posts (separate page)
    profile["activity"] = scrape_activity_page(page, profile_url)

    # Each detail subpage
    for field, path in DETAIL_PAGES.items():
        profile[field] = scrape_detail_page(page, profile_url, path, field)

    return profile


def run_scrape(profile_url: str) -> dict:
    """Scrape a LinkedIn profile and return raw data dict. Called from the API."""
    os.makedirs(SESSION_DIR, exist_ok=True)

    print(f"Starting browser to scrape {profile_url}...")
    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(
            SESSION_DIR,
            headless=False,
            slow_mo=30,
            user_agent="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36",
            viewport={"width": 1280, "height": 800},
        )

        page = context.new_page()
        profile = scrape_profile(page, profile_url)
        context.close()

    return profile


def main():
    if len(sys.argv) < 2:
        print("Usage: python3.12 profile_scraper.py <linkedin_profile_url>")
        print("Example: python3.12 profile_scraper.py https://www.linkedin.com/in/youcef-ouhab/")
        sys.exit(1)

    profile_url = sys.argv[1]
    profile = run_scrape(profile_url)

    with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
        json.dump(profile, f, indent=2, ensure_ascii=False)

    print(f"\nDone! Profile saved to profile.json")

    tc = profile.get("topcard") or {}
    print(f"\n  Name: {tc.get('name', 'N/A')}")
    print(f"  Headline: {tc.get('headline', 'N/A')}")
    print(f"  Location: {tc.get('location', 'N/A')}")
    print(f"  About: {(profile.get('about') or 'N/A')[:100]}...")
    print(f"  Activity/Posts: {len(profile.get('activity') or [])} items")
    print(f"  Experience: {len(profile.get('experience') or [])} items")
    print(f"  Education: {len(profile.get('education') or [])} items")
    print(f"  Skills: {len(profile.get('skills') or [])} items")
    print(f"  Projects: {len(profile.get('projects') or [])} items")
    print(f"  Certifications: {len(profile.get('certifications') or [])} items")
    print(f"  Languages: {len(profile.get('languages') or [])} items")
    print(f"  Volunteering: {len(profile.get('volunteering') or [])} items")


if __name__ == "__main__":
    main()
