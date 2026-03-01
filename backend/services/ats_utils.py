"""ATS (Applicant Tracking System) utilities — keyword extraction and scoring."""

import re


def extract_ats_keywords(text: str) -> set[str]:
    """Extract and normalize keywords for ATS-style matching."""
    stopwords = {
        "the", "a", "an", "and", "or", "but", "in", "on", "at", "to", "for",
        "of", "with", "by", "from", "as", "is", "was", "are", "were", "been",
        "be", "have", "has", "had", "do", "does", "did", "will", "would",
        "could", "should", "may", "might", "must", "shall", "can", "need",
        "le", "la", "les", "un", "une", "des", "et", "ou", "mais", "que",
        "qui", "dans", "sur", "avec", "pour", "par", "de", "du", "au", "aux",
    }
    words = re.findall(r"[a-zA-ZÀ-ÿ0-9]+(?:-[a-zA-ZÀ-ÿ0-9]+)*", text.lower())
    return {w for w in words if len(w) > 1 and w not in stopwords}


def normalize_skill(s: str) -> str:
    """Normalize skill for comparison."""
    return s.lower().strip()


def compute_ats_score(profile: dict, job: dict) -> tuple[int, list[str], list[str]]:
    """
    Compute ATS-style match score.
    Returns (match_pct, matching_skills, missing_skills).
    """
    job_desc = job.get("description", "") or ""
    job_skills_raw = job.get("skills") or []
    job_skill_values = [
        s.get("value", "") for s in job_skills_raw
        if "compétence" in (s.get("section") or "").lower()
        or "skill" in (s.get("section") or "").lower()
    ]

    profile_skills = set()
    user_skills = profile.get("skills") or []
    if isinstance(user_skills, list):
        for s in user_skills:
            if isinstance(s, str):
                profile_skills.add(normalize_skill(s))
            elif isinstance(s, dict):
                for v in s.values() if isinstance(s, dict) else []:
                    if isinstance(v, str):
                        profile_skills.add(normalize_skill(v))
                    elif isinstance(v, list):
                        for item in v:
                            if isinstance(item, str):
                                profile_skills.add(normalize_skill(item))

    hard_skills = profile.get("hard_skills") or []
    if isinstance(hard_skills, list):
        for s in hard_skills:
            if isinstance(s, str):
                profile_skills.add(normalize_skill(s))
            elif isinstance(s, dict):
                for v in (s.values() if isinstance(s, dict) else []):
                    if isinstance(v, str):
                        profile_skills.add(normalize_skill(v))
                    elif isinstance(v, list):
                        for item in v:
                            if isinstance(item, str):
                                profile_skills.add(normalize_skill(item))

    job_keywords = extract_ats_keywords(job_desc)
    for sk in job_skill_values:
        job_keywords.update(extract_ats_keywords(sk))

    profile_keywords = set(profile_skills)
    about = profile.get("about") or profile.get("summary") or ""
    if isinstance(about, str):
        profile_keywords |= extract_ats_keywords(about)
    elif isinstance(about, dict):
        profile_keywords |= extract_ats_keywords(str(about))

    overlap = job_keywords & profile_keywords
    for jk in job_keywords:
        for pk in profile_keywords:
            if jk in pk or pk in jk:
                overlap.add(jk)
                overlap.add(pk)

    if not job_keywords:
        match_pct = 50
        matching = list(profile_skills)[:5]
        missing = []
    else:
        match_pct = min(100, int((len(overlap) / len(job_keywords)) * 100) + 10)
        match_pct = max(0, min(100, match_pct))
        matching = []
        for sk in profile_skills:
            for jk in job_keywords:
                if sk in jk or jk in sk or normalize_skill(sk) == normalize_skill(jk):
                    matching.append(sk)
                    break
        matching = list(dict.fromkeys(matching))[:10]
        missing = [jk for jk in list(job_keywords)[:15] if jk not in profile_keywords and len(jk) > 2][:8]

    return match_pct, matching, missing
