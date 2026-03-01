"""Interview service — AI-powered mock interview with adaptive questions and feedback."""

import os
import json
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


class InterviewService:
    """Service for conducting mock interviews with job-specific questions and feedback."""

    def generate_question(
        self,
        user_profile: dict,
        job: dict,
        history: list[dict],
        is_first: bool = False,
    ) -> str:
        """Generate the next interview question based on job and conversation history."""
        job_title = (job.get("title") or "").replace(" with verification", "")
        job_company = job.get("company", "N/A")
        job_desc = (job.get("description") or "")[:1200]

        history_text = ""
        for h in history[-6:]:
            history_text += f"\n{h.get('role', '').upper()}: {h.get('content', '')}"

        prompt = f"""You are conducting a mock job interview for a {job_title} position at {job_company}.

Candidate: {user_profile.get('name', 'Student')}, studying {user_profile.get('field', 'N/A')} at {user_profile.get('university', 'N/A')}.
Skills: {', '.join(user_profile.get('skills', [])[:12])}

Job description: {job_desc}

{"This is the FIRST question. Start with a warm greeting and ask them to introduce themselves and explain their interest in this role." if is_first else f"Previous conversation:{history_text}\n\nAsk the NEXT interview question. Vary between technical questions, behavioral/situational questions, and culture fit. Keep it concise (2-3 sentences)."}"""

        try:
            response = MODEL.generate_content(prompt)
            return (response.text or "").strip()
        except Exception as e:
            print(f"Interview question error: {e}")
            if is_first:
                return f"Welcome! Thank you for interviewing for the {job_title} position at {job_company}. Can you start by telling me about yourself and what drew you to this role?"
            return "Can you tell me about a challenging project you've worked on and how you handled it?"

    def generate_feedback(
        self,
        user_profile: dict,
        job: dict,
        history: list[dict],
    ) -> str:
        """Generate constructive feedback on the candidate's latest answer."""
        job_title = (job.get("title") or "").replace(" with verification", "")

        history_text = ""
        for h in history[-4:]:
            history_text += f"\n{h.get('role', '').upper()}: {h.get('content', '')}"

        prompt = f"""You are an interview coach reviewing a candidate's answer in a mock interview for {job_title} at {job.get('company', 'N/A')}.

Recent exchange:{history_text}

Give brief, constructive feedback on their LAST answer (2-3 sentences):
- What they did well
- What could be improved
- A specific tip for answering this type of question better

Be encouraging but honest. Keep it concise."""

        try:
            response = MODEL.generate_content(prompt)
            return (response.text or "").strip()
        except Exception as e:
            print(f"Interview feedback error: {e}")
            return "Good answer! Consider adding more specific examples from your experience to make your response more compelling."
