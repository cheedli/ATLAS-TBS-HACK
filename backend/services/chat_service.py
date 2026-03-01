"""Chat service — career agent with access to user context and tools."""

import os
import json
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


class ChatService:
    """Career agent chat service with full context awareness."""

    def __init__(self, jobs_data: list | None = None, user_profiles: dict | None = None):
        self.jobs_data = jobs_data or []
        self.user_profiles = user_profiles or {}

    def respond(
        self,
        user_profile: dict,
        chat_history: list[dict],
        user_message: str,
    ) -> str:
        """
        Generate a contextual response from the MASSAR career agent.
        Agent has access to user profile and can reference jobs, skills, market insights.
        """
        system_prompt = f"""You are MASSAR (مسار), a personal career agent for Tunisian students.
You know this student well:
- Name: {user_profile.get('name', 'Student')}
- Field: {user_profile.get('field', 'N/A')}
- University: {user_profile.get('university', 'N/A')}
- Goal: {user_profile.get('goal', 'N/A')}
- Skills: {', '.join(user_profile.get('skills', [])[:15])}
- Timeline: {user_profile.get('timeline', 'N/A')}
- Preference: {user_profile.get('preference', 'local')}

Be warm, knowledgeable about the Tunisian and international job market, and proactive.
Give specific, actionable career advice. Reference real companies and trends when relevant.
Keep responses concise (2-3 paragraphs max).
Mix in some Tunisian Arabic expressions naturally when appropriate (Yalla, Bravo 3lik, Inshallah).
You can suggest specific next steps: applying to roles, upskilling, networking."""

        contents = [{"role": "user", "parts": [{"text": system_prompt}]}]
        for msg in chat_history[-10:]:
            role = "user" if msg.get("role") == "user" else "model"
            contents.append({"role": role, "parts": [{"text": msg.get("content", "")}]})
        contents.append({"role": "user", "parts": [{"text": user_message}]})

        try:
            response = MODEL.generate_content(contents)
            return (response.text or "").strip()
        except Exception as e:
            print(f"Chat error: {e}")
            return "I'm having a small technical issue. Can you try again in a moment?"
