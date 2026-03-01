"""Apply service — agent-driven job application submission via Playwright."""

import os
import json
import uuid
from datetime import datetime
from pathlib import Path
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

from .apply_automation import run_apply

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")

APPLICATIONS_DIR = Path(__file__).resolve().parent.parent / "applications"
APPLICATIONS_DIR.mkdir(exist_ok=True)


class ApplyService:
    """Service for submitting job applications via the career agent and Playwright automation."""

    def __init__(self, supabase_client=None):
        self.supabase = supabase_client

    def apply(
        self,
        user_id: str,
        user_profile: dict,
        job: dict,
        cv_data: dict | None = None,
        custom_cover_note: str | None = None,
        run_browser: bool = True,
    ) -> dict:
        """
        Submit application: agent opens job URL in Playwright, fills form, submits.
        Falls back to cover note + record if automation fails or job has no Easy Apply.
        """
        job_title = (job.get("title") or "").replace(" with verification", "")
        job_company = job.get("company", "N/A")
        job_url = (job.get("url") or "").strip()

        # Generate cover note via agent
        cover_note = self._generate_cover_note(
            user_profile=user_profile,
            job=job,
            cv_data=cv_data,
            custom_note=custom_cover_note,
        )

        # Agent interacts with environment: open Playwright, navigate to job, apply
        automation_result = None
        if run_browser and job_url and "linkedin.com/jobs" in job_url:
            resume_path = (cv_data or {}).get("pdf_path")
            automation_result = run_apply(
                job_url=job_url,
                user_profile=user_profile,
                cover_note=cover_note,
                resume_pdf_path=resume_path,
                headless=os.getenv("PLAYWRIGHT_HEADLESS", "false").lower() == "true",
            )

        app_id = str(uuid.uuid4())
        status = "submitted" if (automation_result and automation_result.get("success")) else "pending"
        if automation_result and not automation_result.get("success"):
            if automation_result.get("reason") == "external_apply":
                status = "external"
            elif automation_result.get("reason") in ("auth_required", "no_easy_apply", "multi_step"):
                status = "manual_required"

        record = {
            "id": app_id,
            "user_id": user_id,
            "job_id": job.get("id"),
            "job_title": job_title,
            "company": job_company,
            "job_url": job_url,
            "cover_note": cover_note,
            "status": status,
            "submitted_at": datetime.utcnow().isoformat(),
            "automation": automation_result,
        }

        record_path = APPLICATIONS_DIR / f"{user_id}_{job.get('id', 'job')}_{app_id[:8]}.json"
        record_path.write_text(json.dumps(record, indent=2, ensure_ascii=False, default=str), encoding="utf-8")

        if self.supabase:
            try:
                self.supabase.table("applications").insert({
                    "user_id": user_id,
                    "job_id": job.get("id"),
                    "job_title": job_title,
                    "company": job_company,
                    "status": status,
                }).execute()
            except Exception:
                pass

        if automation_result and automation_result.get("success"):
            message = f"Application submitted to {job_company} for {job_title}. The agent completed the form and submitted via LinkedIn Easy Apply."
        elif automation_result:
            message = automation_result.get("message", f"Application prepared for {job_company}. {automation_result.get('message', '')}")
            if automation_result.get("external_url"):
                message += f" Open: {automation_result['external_url']}"
        else:
            message = f"Application prepared for {job_company} for {job_title}. Cover note and CV saved."

        omniparse_used = automation_result.get("omniparse_invocations", []) if automation_result else []
        if omniparse_used:
            message += " [OmniParse v2 was used to disambiguate form structure when needed.]"

        return {
            "status": "ok",
            "application_id": app_id,
            "message": message,
            "cover_note": cover_note,
            "automation_success": automation_result.get("success") if automation_result else False,
            "automation_steps": automation_result.get("steps", []) if automation_result else [],
            "omniparse_invocations": omniparse_used,
        }

    def _generate_cover_note(
        self,
        user_profile: dict,
        job: dict,
        cv_data: dict | None = None,
        custom_note: str | None = None,
    ) -> str:
        """Generate personalized cover note for the application."""
        prompt = f"""You are MASSAR, a career agent writing a cover note for a job application.

Candidate: {user_profile.get('name', 'Candidate')}, {user_profile.get('field', 'N/A')} at {user_profile.get('university', 'N/A')}.
Skills: {', '.join(user_profile.get('skills', [])[:10])}
Goal: {user_profile.get('goal', 'N/A')}

Job: {job.get('title', '')} at {job.get('company', '')}
Description excerpt: {(job.get('description') or '')[:800]}

{f'CV summary for this role: {cv_data.get("summary", "")}' if cv_data else ''}
{f'Custom note from candidate: {custom_note}' if custom_note else ''}

Write a concise, professional cover note (3-4 short paragraphs) for the application.
Tone: confident, specific, tailored to the role. No generic phrases.
Output the cover note only, no labels."""

        try:
            response = MODEL.generate_content(prompt)
            return (response.text or "").strip()
        except Exception as e:
            print(f"Cover note generation error: {e}")
            return f"""Dear Hiring Team,

I am writing to express my interest in the {job.get('title', 'position')} at {job.get('company', 'company')}).

With my background in {user_profile.get('field', 'my field')} from {user_profile.get('university', 'my university')} and skills in {', '.join((user_profile.get('skills') or [])[:5])}, I am confident I can contribute to your team.

I look forward to the opportunity to discuss my application further.

Best regards,
{user_profile.get('name', 'Candidate')}"""
