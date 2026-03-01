"""Smart comment service — AI-generated LinkedIn engagement comments."""

import os
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


class SmartCommentService:
    """Service for generating smart, engaging LinkedIn comments."""

    def generate(
        self,
        user_profile: dict,
        post_context: dict,
    ) -> str:
        """
        Generate a professional, engaging comment for a LinkedIn post.
        post_context: person, role, post_topic, company, etc.
        """
        person = post_context.get("person", "the author")
        role = post_context.get("role", "professional")
        post_topic = post_context.get("post_topic", "their post")
        company = post_context.get("company", "")

        prompt = f"""You are MASSAR, a career agent helping a Tunisian student craft a smart LinkedIn comment.

Student: {user_profile.get('name', 'Candidate')}, {user_profile.get('field', 'N/A')} at {user_profile.get('university', 'N/A')}.
Skills: {', '.join(user_profile.get('skills', [])[:8])}

Post context: {person} ({role}) posted about "{post_topic}"{f' at {company}' if company else ''}.

Write a professional, engaging comment (2-3 sentences) that:
- Adds genuine value or insight
- References the Tunisian tech/career ecosystem when relevant
- Shows interest without being sycophantic
- Could lead to a connection or conversation
- Is natural and conversational

Output the comment only. No quotes or labels."""

        try:
            response = MODEL.generate_content(prompt)
            return (response.text or "").strip()
        except Exception as e:
            print(f"Smart comment error: {e}")
            return f"Great insights on {post_topic}! As someone in the Tunisian tech scene, I've seen this trend firsthand. Would love to connect and discuss further!"
