import os
import json
import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()

genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
model = genai.GenerativeModel("gemini-2.0-flash")


def generate_notification_text(user_name: str, user_profile: dict, notif_type: str, notif_context: str) -> dict:
    prompt = f"""You are MASSAR, a proactive career agent for Tunisian students.
Generate a push notification for {user_name}.

Profile: {user_profile.get('field', 'N/A')} at {user_profile.get('university', 'N/A')}, goal: {user_profile.get('goal', 'N/A')}, skills: {', '.join(user_profile.get('skills', []))}.

Type: {notif_type}
Context: {notif_context}

Return ONLY valid JSON:
- "title": max 30 chars, one emoji at start
- "short_message": max 50 chars, punchy lock-screen text
- "body": 2-3 sentences, personalized detail for in-app view

Good short_message examples: "Vermeg hiring — 87% match!", "Docker trending +40%", "11 days since last commit"

Raw JSON only. No markdown."""

    try:
        response = model.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        result = json.loads(text)
        # Ensure all keys exist
        if "short_message" not in result:
            result["short_message"] = result.get("body", notif_context)[:50]
        if "body" not in result:
            result["body"] = notif_context
        return result
    except Exception as e:
        print(f"Gemini notification error: {e}")
        return {
            "title": f"Hey {user_name}!",
            "short_message": notif_context[:50],
            "body": notif_context,
        }


def clean_profile_data(raw_profile: dict) -> dict:
    """Send raw scraped/manual profile data to Gemini to clean and structure for CV generation."""
    prompt = f"""Clean, normalize, and structure the provided data into a well organized JSON format suitable for CV generation.

Your task is to extract, infer when clearly possible, and categorize all relevant information with a high level of detail and accuracy. The output must be fully structured and machine readable.

Requirements:
- Remove duplicates, noise, and irrelevant content
- Standardize naming, dates, and formats
- Organize the data into clear sections
- Be explicit and detailed, as the data will be used directly to generate a professional CV

Mandatory JSON Sections:
- personal_information
- professional_summary
- education
- work_experience
- projects
- hard_skills (Technical skills, Tools and technologies, Programming languages or domain specific skills)
- soft_skills (Communication, Leadership, Teamwork, Problem solving)
- interests (Professional interests, Personal interests relevant to career positioning)
- certifications
- languages
- achievements (or awards if available)

Additional Guidelines:
- Infer skills and competencies only when they are strongly supported by the data
- Do not invent information
- Use clear, descriptive field names
- Prefer arrays over long text blocks when possible
- Keep descriptions concise but informative

Output Format:
- Return only valid JSON
- No explanations, comments, or extra text outside the JSON

Raw profile data:
{json.dumps(raw_profile, ensure_ascii=False)}"""

    try:
        response = model.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        return json.loads(text)
    except Exception as e:
        print(f"Gemini profile clean error: {e}")
        return raw_profile


def chat_response(user_profile: dict, chat_history: list, user_message: str) -> str:
    system_prompt = f"""You are MASSAR (مسار), a personal career agent for Tunisian students.
You know this student well:
- Name: {user_profile.get('name', 'Student')}
- Field: {user_profile.get('field', 'N/A')}
- University: {user_profile.get('university', 'N/A')}
- Goal: {user_profile.get('goal', 'N/A')}
- Skills: {', '.join(user_profile.get('skills', []))}
- Timeline: {user_profile.get('timeline', 'N/A')}
- Preference: {user_profile.get('preference', 'local')}

Be warm, knowledgeable about the Tunisian and international job market, and proactive.
Give specific, actionable career advice. Keep responses concise (2-3 paragraphs max).
Mix in some Tunisian Arabic expressions naturally when appropriate."""

    contents = [{"role": "user", "parts": [{"text": system_prompt}]}]
    for msg in chat_history[-10:]:
        role = "user" if msg["role"] == "user" else "model"
        contents.append({"role": role, "parts": [{"text": msg["content"]}]})
    contents.append({"role": "user", "parts": [{"text": user_message}]})

    try:
        response = model.generate_content(contents)
        return response.text
    except Exception as e:
        print(f"Gemini chat error: {e}")
        return "I'm having a small technical issue. Can you try again in a moment?"


def generate_cv(user_profile: dict, job: dict) -> dict:
    """Generate a tailored CV section for a specific job."""
    user_skills = ', '.join(user_profile.get('skills', []))
    job_title = job.get('title', 'N/A').replace(' with verification', '')
    job_company = job.get('company', 'N/A')
    job_desc = (job.get('description', '') or '')[:1500]
    job_skills = ', '.join(s.get('value', '') for s in (job.get('skills') or []) if 'compétence' in s.get('section', '').lower() or 'skill' in s.get('section', '').lower())

    prompt = f"""You are a professional CV writer helping a Tunisian student tailor their CV for a specific job.

Student Profile:
- Name: {user_profile.get('name', 'Student')}
- University: {user_profile.get('university', 'N/A')}
- Field: {user_profile.get('field', 'N/A')}
- Goal: {user_profile.get('goal', 'N/A')}
- Skills: {user_skills}
- Timeline: {user_profile.get('timeline', 'N/A')}

Target Job:
- Title: {job_title}
- Company: {job_company}
- Required Skills: {job_skills}
- Description: {job_desc}

Generate a tailored CV as JSON with these fields:
- "summary": A 2-3 sentence professional summary tailored to this job (highlight relevant skills and aspirations)
- "experience": 2-3 bullet points of relevant experience/projects (infer from their field and skills, make it realistic for a student)
- "skills_match": Array of their skills that are most relevant to this job (from their actual skills list)
- "why_fit": 2-3 sentences explaining why this candidate fits this role

Return ONLY valid JSON. No markdown."""

    try:
        response = model.generate_content(prompt)
        text = response.text.strip()
        if text.startswith("```"):
            text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
        return json.loads(text)
    except Exception as e:
        print(f"Gemini CV error: {e}")
        return {
            "summary": f"Motivated {user_profile.get('field', 'student')} from {user_profile.get('university', 'university')} with skills in {user_skills[:100]}.",
            "experience": "Relevant academic projects and coursework aligned with the role requirements.",
            "skills_match": user_profile.get('skills', [])[:6],
            "why_fit": f"Strong alignment between academic background in {user_profile.get('field', 'their field')} and the requirements for {job_title} at {job_company}.",
        }


def interview_question(user_profile: dict, job: dict, history: list, is_first: bool = False) -> str:
    """Generate an interview question for a specific job."""
    job_title = job.get('title', 'N/A').replace(' with verification', '')
    job_company = job.get('company', 'N/A')
    job_desc = (job.get('description', '') or '')[:1000]

    history_text = ""
    for h in history[-6:]:
        history_text += f"\n{h['role'].upper()}: {h['content']}"

    prompt = f"""You are conducting a mock job interview for a {job_title} position at {job_company}.

Candidate: {user_profile.get('name', 'Student')}, studying {user_profile.get('field', 'N/A')} at {user_profile.get('university', 'N/A')}.
Skills: {', '.join(user_profile.get('skills', []))}

Job description (excerpt): {job_desc}

{'This is the FIRST question. Start with a warm greeting and ask them to introduce themselves and explain their interest in this role.' if is_first else f'Previous conversation:{history_text}'}

{'Ask the NEXT interview question. Vary between:' if not is_first else ''}
{'- Technical questions relevant to the job' if not is_first else ''}
{'- Behavioral/situational questions' if not is_first else ''}
{'- Questions about their projects or experience' if not is_first else ''}
{'- Culture fit questions' if not is_first else ''}

Keep the question concise (2-3 sentences max). Be professional but friendly."""

    try:
        response = model.generate_content(prompt)
        return response.text.strip()
    except Exception as e:
        print(f"Gemini interview question error: {e}")
        if is_first:
            return f"Welcome! Thank you for interviewing for the {job_title} position at {job_company}. Can you start by telling me about yourself and what drew you to this role?"
        return "Can you tell me about a challenging project you've worked on and how you handled it?"


def interview_feedback(user_profile: dict, job: dict, history: list) -> str:
    """Generate feedback on the candidate's latest answer."""
    job_title = job.get('title', 'N/A').replace(' with verification', '')

    history_text = ""
    for h in history[-4:]:
        history_text += f"\n{h['role'].upper()}: {h['content']}"

    prompt = f"""You are an interview coach reviewing a candidate's answer in a mock interview for {job_title} at {job.get('company', 'N/A')}.

Recent exchange:{history_text}

Give brief, constructive feedback on their LAST answer (2-3 sentences):
- What they did well
- What could be improved
- A specific tip for answering this type of question better

Be encouraging but honest. Keep it concise."""

    try:
        response = model.generate_content(prompt)
        return response.text.strip()
    except Exception as e:
        print(f"Gemini interview feedback error: {e}")
        return "Good answer! Consider adding more specific examples from your experience to make your response more compelling."
