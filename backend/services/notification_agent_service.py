"""Notification agent service — market monitoring and personalized alerts."""

import os
import json
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


class NotificationAgentService:
    """Agent that generates personalized notification content based on user profile and context."""

    def generate_notification(
        self,
        user_name: str,
        user_profile: dict,
        notif_type: str,
        notif_context: str,
        action_data: dict | None = None,
    ) -> dict:
        """
        Generate personalized notification text (title, short_message, body).
        """
        action_data = action_data or {}
        profile_summary = f"{user_profile.get('field', 'N/A')} at {user_profile.get('university', 'N/A')}, goal: {user_profile.get('goal', 'N/A')}, skills: {', '.join((user_profile.get('skills') or [])[:8])}"

        prompt = f"""You are MASSAR, a proactive career agent for Tunisian students.
Generate a push notification for {user_name}.

Profile: {profile_summary}

Type: {notif_type}
Context: {notif_context}
Action data: {json.dumps(action_data, ensure_ascii=False)[:200]}

Return ONLY valid JSON:
- "title": max 30 chars, one emoji at start
- "short_message": max 50 chars, punchy lock-screen text
- "body": 2-3 sentences, personalized detail for in-app view

Good short_message examples: "Vermeg hiring — 87% match!", "Docker trending +40%", "11 days since last commit"

Raw JSON only. No markdown."""

        try:
            response = MODEL.generate_content(prompt)
            text = response.text.strip()
            if text.startswith("```"):
                text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
            result = json.loads(text)
            if "short_message" not in result:
                result["short_message"] = (result.get("body", notif_context) or "")[:50]
            if "body" not in result:
                result["body"] = notif_context
            return result
        except Exception as e:
            print(f"Notification generation error: {e}")
            return {
                "title": f"Hey {user_name}!",
                "short_message": (notif_context or "")[:50],
                "body": notif_context,
            }
