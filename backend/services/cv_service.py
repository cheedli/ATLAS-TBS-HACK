"""CV generation service — adaptive tailoring, ATS scoring, LaTeX compilation to PDF."""

import os
import json
import subprocess
import uuid
from pathlib import Path
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

from .ats_utils import compute_ats_score
from .omniparse_v2 import parse_job_requirements

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")

CV_OUTPUT_DIR = Path(__file__).resolve().parent.parent / "cv_outputs"
CV_OUTPUT_DIR.mkdir(exist_ok=True)


def _build_profile_context(profile: dict, structured: dict | None) -> str:
    """Build full profile context for CV generation."""
    parts = []
    parts.append(f"Name: {profile.get('name', 'Candidate')}")
    parts.append(f"University: {profile.get('university', 'N/A')}")
    parts.append(f"Field: {profile.get('field', 'N/A')}")
    parts.append(f"Goal: {profile.get('goal', 'N/A')}")
    parts.append(f"Skills: {', '.join(profile.get('skills') or [])}")
    parts.append(f"Timeline: {profile.get('timeline', 'N/A')}")

    if structured:
        pi = structured.get("personal_information") or {}
        if pi.get("about"):
            parts.append(f"About: {pi['about']}")
        edu = structured.get("education") or []
        if edu:
            parts.append(f"Education: {json.dumps(edu, ensure_ascii=False)[:500]}")
        exp = structured.get("work_experience") or []
        if exp:
            parts.append(f"Experience: {json.dumps(exp, ensure_ascii=False)[:800]}")
        proj = structured.get("projects") or []
        if proj:
            parts.append(f"Projects: {json.dumps(proj, ensure_ascii=False)[:500]}")
        certs = structured.get("certifications") or []
        if certs:
            parts.append(f"Certifications: {json.dumps(certs, ensure_ascii=False)[:300]}")

    return "\n".join(parts)


def _generate_tailored_content(profile_ctx: str, job: dict, match_pct: int, matching: list, missing: list) -> dict:
    """Use Gemini to generate tailored CV sections. OmniParse v2 used when job structure is complex."""
    job_title = (job.get("title") or "").replace(" with verification", "")
    job_company = job.get("company", "N/A")
    job_desc = (job.get("description") or "")[:2000]
    job_skills_raw = job.get("skills") or []
    job_skills = ", ".join(
        s.get("value", "") for s in job_skills_raw
        if "compétence" in (s.get("section") or "").lower() or "skill" in (s.get("section") or "").lower()
    )
    # When job skills are sparse or ambiguous, OmniParse v2 extracts structured requirements
    if not job_skills or len(job_skills_raw) < 3:
        try:
            parsed = parse_job_requirements(job_desc)
            extracted = parsed.get("required_skills", []) + parsed.get("preferred_skills", [])
            if extracted:
                job_skills = ", ".join(extracted[:15])
        except Exception:
            pass

    prompt = f"""You are a professional CV writer tailoring a Tunisian student's CV for a specific job.

Candidate profile:
{profile_ctx}

Target job:
- Title: {job_title}
- Company: {job_company}
- Required skills: {job_skills}
- Description excerpt: {job_desc}

ATS analysis: {match_pct}% match. Matching skills: {matching}. Gaps: {missing}.

Generate a tailored CV as JSON with these exact keys:
- "summary": 2-3 sentence professional summary tailored to this job
- "experience": Array of 3-4 bullet points (strings) of relevant experience, infer from profile
- "skills_match": Array of 5-8 skills from their profile most relevant to this job
- "why_fit": 2-3 sentences explaining why this candidate fits

Return ONLY valid JSON. No markdown."""

    try:
        response = MODEL.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        data = json.loads(text)
        if isinstance(data.get("experience"), list):
            data["experience"] = "\n• ".join(data["experience"])
        return data
    except Exception as e:
        print(f"CV content generation error: {e}")
        return {
            "summary": f"Motivated candidate with relevant skills seeking {job_title} at {job_company}.",
            "experience": "• Relevant academic projects and coursework\n• Strong foundation in required technologies",
            "skills_match": matching[:6] or ["Communication", "Problem Solving", "Teamwork"],
            "why_fit": f"Strong alignment between background and {job_title} requirements at {job_company}.",
        }


def _latex_template(data: dict, profile: dict, job: dict) -> str:
    """Generate LaTeX CV document."""
    name = profile.get("name", "Candidate").replace("&", "\\&").replace("_", "\\_")
    summary = (data.get("summary") or "").replace("&", "\\&").replace("_", "\\_")
    why_fit = (data.get("why_fit") or "").replace("&", "\\&").replace("_", "\\_")
    experience_raw = (data.get("experience") or "").replace("&", "\\&").replace("_", "\\_")
    bullets = [b.strip() for b in experience_raw.split("•") if b.strip()]
    if not bullets:
        bullets = ["Relevant academic and project experience aligned with role requirements."]
    experience_items = "\n".join(f"\\item {b}" for b in bullets[:5])
    skills = data.get("skills_match") or []
    skills_str = ", ".join(str(s).replace("&", "\\&") for s in skills[:10])
    job_title = (job.get("title") or "").replace(" with verification", "").replace("&", "\\&")
    job_company = (job.get("company") or "").replace("&", "\\&")
    match_pct = data.get("match_pct", 0)

    return r"""\documentclass[11pt,a4paper]{article}
\usepackage[utf8]{inputenc}
\usepackage[T1]{fontenc}
\usepackage{geometry}
\usepackage{enumitem}
\usepackage{titlesec}
\geometry{margin=1.2in}
\setlength{\parindent}{0pt}
\titleformat{\section}{\large\bfseries}{\thesection}{1em}{}
\titleformat{\subsection}{\normalsize\bfseries}{\thesubsection}{1em}{}

\begin{document}
\begin{center}
{\LARGE \textbf{""" + name + r"""}} \\[0.3em]
{\normalsize Tailored for """ + job_title + r""" at """ + job_company + r""" \\[0.2em]}
{\small ATS Match: """ + str(match_pct) + r"""\%}
\end{center}
\vspace{0.5em}

\section*{Professional Summary}
""" + summary + r"""

\section*{Why I Fit}
""" + why_fit + r"""

\section*{Relevant Experience}
\begin{itemize}[leftmargin=*]
""" + experience_items + r"""
\end{itemize}

\section*{Key Skills (Aligned with Role)}
""" + skills_str + r"""

\end{document}
"""


def _compile_latex_to_pdf(tex_path: Path, out_dir: Path) -> Path | None:
    """Compile LaTeX file to PDF using pdflatex."""
    try:
        subprocess.run(
            ["pdflatex", "-interaction=nonstopmode", "-output-directory", str(out_dir), tex_path.name],
            capture_output=True,
            text=True,
            timeout=30,
            cwd=str(out_dir),
        )
        pdf_path = out_dir / (tex_path.stem + ".pdf")
        if pdf_path.exists():
            return pdf_path
        return None
    except FileNotFoundError:
        # pdflatex not installed — use alternative: write PDF via reportlab or return tex
        print("pdflatex not found. Install texlive to generate PDFs.")
        return None
    except subprocess.TimeoutExpired:
        return None


class CVService:
    """Service for generating tailored CVs with ATS scoring and PDF output."""

    def __init__(self, user_profiles: dict | None = None):
        self.user_profiles = user_profiles or {}

    def generate(
        self,
        user_id: str,
        user_profile: dict,
        job: dict,
    ) -> dict:
        """
        Generate a tailored CV: ATS score, adaptive content, LaTeX, PDF.
        Returns dict with summary, experience, skills_match, why_fit, match_pct,
        matching_skills, missing_skills, pdf_path (if compiled).
        """
        structured = self.user_profiles.get(user_id) or {}

        # Merge profile for context
        profile_for_ctx = dict(user_profile)
        if structured:
            profile_for_ctx["about"] = (structured.get("personal_information") or {}).get("about", "")
            profile_for_ctx["summary"] = profile_for_ctx.get("about", "")
            hard = structured.get("hard_skills") or []
            if isinstance(hard, list):
                flat = []
                for s in hard:
                    if isinstance(s, str):
                        flat.append(s)
                    elif isinstance(s, dict):
                        for v in s.values() if isinstance(s, dict) else []:
                            if isinstance(v, str):
                                flat.append(v)
                            elif isinstance(v, list):
                                flat.extend(x for x in v if isinstance(x, str))
                if flat:
                    profile_for_ctx.setdefault("skills", [])
                    profile_for_ctx["skills"] = list(set((profile_for_ctx.get("skills") or []) + flat))

        # ATS scoring
        match_pct, matching_skills, missing_skills = compute_ats_score(profile_for_ctx, job)

        # Generate tailored content
        profile_ctx = _build_profile_context(user_profile, structured)
        content = _generate_tailored_content(
            profile_ctx, job, match_pct, matching_skills, missing_skills
        )
        content["match_pct"] = match_pct
        content["matching_skills"] = matching_skills
        content["missing_skills"] = missing_skills

        # LaTeX and PDF
        tex_content = _latex_template(content, user_profile, job)
        file_id = str(uuid.uuid4())[:8]
        tex_path = CV_OUTPUT_DIR / f"cv_{user_id}_{job.get('id', 'job')}_{file_id}.tex"
        tex_path.write_text(tex_content, encoding="utf-8")

        pdf_path = _compile_latex_to_pdf(tex_path, CV_OUTPUT_DIR)
        if pdf_path:
            content["pdf_path"] = str(pdf_path)
            content["pdf_url"] = f"/cv/download/{pdf_path.name}"

        return {
            "summary": content.get("summary", ""),
            "experience": content.get("experience", ""),
            "skills_match": content.get("skills_match", []),
            "why_fit": content.get("why_fit", ""),
            "match_pct": match_pct,
            "matching_skills": matching_skills,
            "missing_skills": missing_skills,
            "pdf_path": content.get("pdf_path"),
            "pdf_url": content.get("pdf_url"),
        }
