"""OmniParse v2 — structured extraction when the agent needs to disambiguate or parse complex content."""

import os
import json
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


def parse_form_structure(page_text: str, context: str = "") -> dict:
    """
    OmniParse v2: Extract structured form field definitions from raw page content.
    Used when the agent is lost and needs to understand what inputs exist and how to map them.
    """
    prompt = f"""You are OmniParse v2 — a document parsing system that extracts structured data from unstructured content.

Context: {context or "Job application form"}

Raw page content (HTML text, labels, placeholders):
---
{page_text[:6000]}
---

Extract form structure as JSON with this exact schema:
{{
  "fields": [
    {{"label": "field label or placeholder", "type": "text|email|phone|file|select|textarea", "hint": "what value to use"}}
  ],
  "submit_button_text": "exact button text if visible",
  "next_button_text": "exact text if multi-step"
}}

Return ONLY valid JSON. No markdown."""

    try:
        response = MODEL.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        return json.loads(text)
    except Exception as e:
        return {"fields": [], "error": str(e)}


def parse_choice_options(raw_options: str, question: str = "") -> dict:
    """
    OmniParse v2: When multiple options exist, extract them and recommend the best choice.
    """
    prompt = f"""You are OmniParse v2 — a parsing system that disambiguates options and recommends choices.

Question/context: {question or "Select the correct option"}

Raw options or choices (labels, dropdown items, buttons):
---
{raw_options[:3000]}
---

Return JSON:
{{
  "options": ["option1", "option2", ...],
  "recommended_index": 0,
  "reason": "brief reason for recommendation"
}}

Return ONLY valid JSON. No markdown."""

    try:
        response = MODEL.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        return json.loads(text)
    except Exception as e:
        return {"options": [], "recommended_index": 0, "error": str(e)}


def parse_job_requirements(job_text: str) -> dict:
    """
    OmniParse v2: Extract structured requirements from job description when matching is ambiguous.
    """
    prompt = f"""You are OmniParse v2 — extract structured requirements from job postings.

Job content:
---
{job_text[:4000]}
---

Return JSON:
{{
  "required_skills": ["skill1", "skill2"],
  "preferred_skills": ["skill1"],
  "experience_level": "entry|mid|senior|intern",
  "key_phrases": ["phrase1", "phrase2"]
}}

Return ONLY valid JSON. No markdown."""

    try:
        response = MODEL.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        return json.loads(text)
    except Exception as e:
        return {"required_skills": [], "error": str(e)}
