from playwright.sync_api import sync_playwright
import time
import json
import os
import sys

SESSION_DIR = os.path.join(os.path.dirname(__file__), "browser_session")
OUTPUT_FILE = os.path.join(os.path.dirname(__file__), "jobs.json")
URL = "https://www.linkedin.com/jobs/collections/recommended/?discover=recommended&discoveryOrigin=JOBS_HOME_JYMBII"

JOBS_PER_PAGE = 24
DEFAULT_PAGES = 3


def get_job_details(page):
    """Extract description, preferences tags, and skills from the detail panel."""
    try:
        page.wait_for_selector("#job-details", timeout=8000)
    except Exception:
        return "N/A", [], []

    # Description
    desc_el = page.query_selector("#job-details")
    description = desc_el.inner_text().strip() if desc_el else "N/A"

    # Preferences tags (Sur site, Temps plein, skills match, etc.)
    preferences = []
    pref_buttons = page.query_selector_all(".job-details-fit-level-preferences button")
    for btn in pref_buttons:
        text = btn.inner_text().strip()
        if text:
            preferences.append(text)

    # Click the skills button to open the modal (if present)
    skills = []
    pref_buttons = page.query_selector_all(".job-details-fit-level-preferences button")
    skills_btn = None
    for btn in pref_buttons:
        if "compétence" in btn.inner_text().lower() or "skill" in btn.inner_text().lower():
            skills_btn = btn
            break

    if skills_btn:
        try:
            skills_btn.click()
            # Wait for modal content to fully render
            page.wait_for_selector(".job-details-preferences-and-skills__modal-section li", timeout=6000)
            time.sleep(0.5)

            # Extract all sections (Préférences + Compétences) from the modal
            sections = page.query_selector_all(".job-details-preferences-and-skills__modal-section")
            for section in sections:
                heading_el = section.query_selector("h3")
                heading = heading_el.inner_text().strip() if heading_el else "Unknown"
                items = section.query_selector_all("li")
                for item in items:
                    text = item.inner_text().strip()
                    if text:
                        skills.append({"section": heading, "value": text})

            # Close the modal
            close_btn = page.query_selector("[data-test-modal-close-btn]")
            if close_btn:
                close_btn.click()
                time.sleep(0.3)
        except Exception:
            pass

    return description, preferences, skills


def scrape_page(page, page_num):
    """Scrape all job cards on the current page."""
    jobs = []
    seen_ids = set()

    page.wait_for_selector("li[data-occludable-job-id]", timeout=20000)
    time.sleep(2)

    cards = page.query_selector_all("li[data-occludable-job-id]")

    for card in cards:
        job_id = card.get_attribute("data-occludable-job-id")
        if not job_id or job_id in seen_ids:
            continue
        seen_ids.add(job_id)

        card.scroll_into_view_if_needed()
        time.sleep(0.2)

        link_el = card.query_selector("a.job-card-container__link")
        title = link_el.get_attribute("aria-label").strip() if link_el else "N/A"

        href = link_el.get_attribute("href") if link_el else ""
        if href:
            href = "https://www.linkedin.com" + href.split("?")[0]

        company_el = card.query_selector(".artdeco-entity-lockup__subtitle span")
        company = company_el.inner_text().strip() if company_el else "N/A"

        location_el = card.query_selector(".job-card-container__metadata-item") or \
                      card.query_selector(".artdeco-entity-lockup__caption span")
        location = location_el.inner_text().strip() if location_el else "N/A"

        print(f"  [page {page_num}] [{len(jobs)+1}] {title} @ {company}")

        try:
            link_el.click()
            time.sleep(1.5)
        except Exception:
            pass

        description, preferences, skills = get_job_details(page)
        print(f"       → {description[:80]}...")
        print(f"       → preferences: {preferences}")

        jobs.append({
            "id": job_id,
            "title": title,
            "company": company,
            "location": location,
            "url": href,
            "description": description,
            "preferences": preferences,
            "skills": skills,
        })

    return jobs


def scrape_jobs(page, max_pages=DEFAULT_PAGES):
    all_jobs = []

    for page_num in range(1, max_pages + 1):
        start = (page_num - 1) * JOBS_PER_PAGE
        paged_url = URL if page_num == 1 else f"{URL}&start={start}"
        print(f"\n--- Page {page_num}/{max_pages} (start={start}) ---")
        page.goto(paged_url)
        page.wait_for_load_state("domcontentloaded", timeout=30000)
        time.sleep(2)

        jobs = scrape_page(page, page_num)
        all_jobs.extend(jobs)
        print(f"  Page {page_num} done: {len(jobs)} jobs scraped")

    return all_jobs


def main():
    # Allow passing number of pages as CLI arg: python3.12 linkedin_scraper.py 5
    max_pages = int(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_PAGES

    print(f"Starting browser | target: {max_pages} pages ({max_pages * JOBS_PER_PAGE} jobs)")
    os.makedirs(SESSION_DIR, exist_ok=True)

    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(
            SESSION_DIR,
            headless=False,
            slow_mo=30,
            user_agent="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36",
            viewport={"width": 1280, "height": 800},
        )

        page = context.new_page()
        page.goto(URL)
        page.wait_for_load_state("domcontentloaded", timeout=30000)
        time.sleep(2)

        if "authwall" in page.url or "login" in page.url or "checkpoint" in page.url:
            print("\nNot logged in! Please log in in the browser, then press Enter here.")
            input()
            page.goto(URL)
            page.wait_for_load_state("domcontentloaded", timeout=30000)
            time.sleep(2)

        jobs = scrape_jobs(page, max_pages=max_pages)

        with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
            json.dump(jobs, f, indent=2, ensure_ascii=False)

        print(f"\nDone! Scraped {len(jobs)} jobs → saved to jobs.json")
        context.close()


if __name__ == "__main__":
    main()
