"""Job match service — ATS-based scoring and skill gap analysis."""

import re
from typing import Any

from .ats_utils import compute_ats_score
from .omniparse_v2 import parse_job_requirements


class JobMatchService:
    """Service for computing job-candidate match scores using ATS-style keyword analysis."""

    def compute_match(
        self,
        user_profile: dict,
        job: dict,
        structured_profile: dict | None = None,
    ) -> dict:
        """
        Compute ATS-based match score. OmniParse v2 used when job requirements are ambiguous.
        Returns match_pct, matching_skills, missing_skills.
        """
        profile = dict(user_profile)
        job_for_match = dict(job)
        job_skills_raw = job.get("skills") or []
        if len(job_skills_raw) < 3:
            try:
                parsed = parse_job_requirements(job.get("description", "") or "")
                extracted = parsed.get("required_skills", []) + parsed.get("preferred_skills", [])
                if extracted:
                    job_for_match["skills"] = [{"section": "Compétences", "value": s} for s in extracted[:20]]
            except Exception:
                pass
        if structured_profile:
            hard = structured_profile.get("hard_skills") or []
            if isinstance(hard, list):
                flat = []
                for s in hard:
                    if isinstance(s, str):
                        flat.append(s)
                    elif isinstance(s, dict):
                        for v in (s.values() if isinstance(s, dict) else []):
                            if isinstance(v, str):
                                flat.append(v)
                            elif isinstance(v, list):
                                flat.extend(x for x in v if isinstance(x, str))
                if flat:
                    profile.setdefault("skills", [])
                    profile["skills"] = list(set((profile.get("skills") or []) + flat))
            pi = structured_profile.get("personal_information") or {}
            if pi.get("about"):
                profile["about"] = pi["about"]
            if pi.get("summary"):
                profile["summary"] = pi["summary"]

        match_pct, matching_skills, missing_skills = compute_ats_score(profile, job_for_match)

        return {
            "match_pct": match_pct,
            "matching_skills": matching_skills,
            "missing_skills": missing_skills,
        }
