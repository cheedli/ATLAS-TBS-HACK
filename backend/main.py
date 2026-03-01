import json
import uuid
from pathlib import Path
from typing import List, Optional, Dict
from contextlib import asynccontextmanager

import asyncio
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel

from supabase_client import supabase
from gemini_service import clean_profile_data
from firebase_service import init_firebase
from scheduler import start_scheduler
from profile_scraper import run_scrape

from services import (
    CVService,
    JobMatchService,
    ApplyService,
    InterviewService,
    ChatService,
    SmartCommentService,
    NotificationAgentService,
    get_agent,
)

scheduler_instance = None

# Load scraped jobs from JSON
JOBS_FILE = Path(__file__).parent / "jobs.json"
JOBS_DATA = []
if JOBS_FILE.exists():
    with open(JOBS_FILE, "r", encoding="utf-8") as f:
        JOBS_DATA = json.load(f)

# In-memory store for swipes and interview sessions
user_swipes: Dict[str, Dict[str, str]] = {}  # user_id -> {job_id: "left"|"right"}
interview_sessions: Dict[str, dict] = {}  # session_id -> session data

# Agentic services
cv_service: Optional[CVService] = None
job_match_service: Optional[JobMatchService] = None
apply_service: Optional[ApplyService] = None
interview_service: Optional[InterviewService] = None
chat_service: Optional[ChatService] = None
smart_comment_service: Optional[SmartCommentService] = None
notification_agent_service: Optional[NotificationAgentService] = None
agent: Optional["MassarAgent"] = None


@asynccontextmanager
async def lifespan(app: FastAPI):
    global scheduler_instance, cv_service, job_match_service, apply_service
    global interview_service, chat_service, smart_comment_service, notification_agent_service, agent
    init_firebase()
    cv_service = CVService(user_profiles=user_profiles)
    job_match_service = JobMatchService()
    apply_service = ApplyService(supabase_client=supabase)
    interview_service = InterviewService()
    chat_service = ChatService(jobs_data=JOBS_DATA, user_profiles=user_profiles)
    smart_comment_service = SmartCommentService()
    notification_agent_service = NotificationAgentService()
    agent = get_agent(cv_service=cv_service, job_match_service=job_match_service, user_profiles=user_profiles)
    scheduler_instance = start_scheduler()
    yield
    if scheduler_instance:
        scheduler_instance.shutdown()


app = FastAPI(title="MASSAR API", version="2.0.0", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# --- Models ---
class UserCreate(BaseModel):
    name: str
    email: Optional[str] = None
    university: Optional[str] = None
    field: Optional[str] = None
    goal: Optional[str] = None
    skills: List[str] = []
    timeline: Optional[str] = None
    preference: str = "local"


class FCMTokenRegister(BaseModel):
    user_id: str
    token: str
    platform: str = "android"


class ChatRequest(BaseModel):
    user_id: str
    message: str


class SwipeRequest(BaseModel):
    user_id: str
    job_id: str
    direction: str  # "left" or "right"


class CVRequest(BaseModel):
    user_id: str
    job_id: str


class InterviewStartRequest(BaseModel):
    user_id: str
    job_id: str


class InterviewAnswerRequest(BaseModel):
    user_id: str
    session_id: str
    answer: str


class ApplyRequest(BaseModel):
    user_id: str
    job_id: str


class LinkedInScrapeRequest(BaseModel):
    linkedin_url: str


class ManualProfileRequest(BaseModel):
    personal_information: dict
    education: Optional[List[dict]] = []
    work_experience: Optional[List[dict]] = []
    projects: Optional[List[dict]] = []
    hard_skills: Optional[List[str]] = []
    soft_skills: Optional[List[str]] = []
    certifications: Optional[List[dict]] = []
    languages: Optional[List[str]] = []
    interests: Optional[List[str]] = []
    achievements: Optional[List[str]] = []


# --- Health ---
@app.get("/health")
def health():
    return {
        "status": "ok",
        "service": "MASSAR API",
        "version": "2.0.0",
        "agentic": True,
        "agent": "MassarAgent",
    }


# --- Users ---
@app.post("/users")
def create_user(user: UserCreate):
    result = supabase.table("users").insert(user.model_dump()).execute()
    if not result.data:
        raise HTTPException(status_code=500, detail="Failed to create user")
    return result.data[0]


@app.get("/users/{user_id}")
def get_user(user_id: str):
    result = supabase.table("users").select("*").eq("id", user_id).execute()
    if not result.data:
        raise HTTPException(status_code=404, detail="User not found")
    return result.data[0]


# --- FCM ---
@app.post("/fcm-token")
def register_fcm_token(payload: FCMTokenRegister):
    result = (
        supabase.table("fcm_tokens")
        .upsert(payload.model_dump(), on_conflict="user_id,token")
        .execute()
    )
    return {"status": "ok", "data": result.data}


# --- Notifications ---
@app.get("/notifications/{user_id}")
def get_notifications(user_id: str, limit: int = 50):
    result = (
        supabase.table("notifications_log")
        .select("*")
        .eq("user_id", user_id)
        .order("sent_at", desc=True)
        .limit(limit)
        .execute()
    )
    return result.data


@app.post("/notifications/{notification_id}/read")
def mark_notification_read(notification_id: str):
    supabase.table("notifications_log").update({"read": True}).eq("id", notification_id).execute()
    return {"status": "ok"}


# --- Chat ---
@app.post("/chat")
def chat(payload: ChatRequest):
    user_resp = supabase.table("users").select("*").eq("id", payload.user_id).execute()
    if not user_resp.data:
        raise HTTPException(status_code=404, detail="User not found")
    user = user_resp.data[0]

    history_resp = (
        supabase.table("chat_history")
        .select("role, content")
        .eq("user_id", payload.user_id)
        .order("created_at", desc=False)
        .limit(20)
        .execute()
    )
    history = history_resp.data

    supabase.table("chat_history").insert({
        "user_id": payload.user_id,
        "role": "user",
        "content": payload.message,
    }).execute()

    ai_reply = chat_service.respond(user, history, payload.message)

    supabase.table("chat_history").insert({
        "user_id": payload.user_id,
        "role": "assistant",
        "content": ai_reply,
    }).execute()

    return {"reply": ai_reply}


@app.get("/chat/{user_id}")
def get_chat_history(user_id: str):
    result = (
        supabase.table("chat_history")
        .select("*")
        .eq("user_id", user_id)
        .order("created_at", desc=False)
        .execute()
    )
    return result.data


# --- Jobs (from LinkedIn scraper) ---
@app.get("/jobs")
def get_jobs():
    """Return all scraped jobs."""
    return JOBS_DATA


@app.post("/jobs/swipe")
def swipe_job(payload: SwipeRequest):
    """Record a swipe on a job."""
    if payload.user_id not in user_swipes:
        user_swipes[payload.user_id] = {}
    user_swipes[payload.user_id][payload.job_id] = payload.direction
    return {"status": "ok", "direction": payload.direction}


@app.get("/jobs/accepted/{user_id}")
def get_accepted_jobs(user_id: str):
    """Return all right-swiped jobs for a user."""
    swipes = user_swipes.get(user_id, {})
    accepted_ids = {jid for jid, d in swipes.items() if d == "right"}
    return [j for j in JOBS_DATA if j["id"] in accepted_ids]


@app.get("/jobs/match/{user_id}/{job_id}")
def get_job_match(user_id: str, job_id: str):
    """Agentic ATS-based match analysis (OmniParse v2 when ambiguous)."""
    user_resp = supabase.table("users").select("*").eq("id", user_id).execute()
    if not user_resp.data:
        raise HTTPException(status_code=404, detail="User not found")
    user = user_resp.data[0]

    job = next((j for j in JOBS_DATA if j["id"] == job_id), None)
    if not job:
        raise HTTPException(status_code=404, detail="Job not found")

    structured = user_profiles.get(user_id)
    return agent.run_compute_match(user, job, structured)


# --- CV Generation ---
@app.post("/cv/generate")
def gen_cv(payload: CVRequest):
    """Agentic CV generation: ATS scoring, OmniParse v2 when sparse, LaTeX PDF."""
    user_resp = supabase.table("users").select("*").eq("id", payload.user_id).execute()
    if not user_resp.data:
        raise HTTPException(status_code=404, detail="User not found")
    user = user_resp.data[0]

    job = next((j for j in JOBS_DATA if j["id"] == payload.job_id), None)
    if not job:
        raise HTTPException(status_code=404, detail="Job not found")

    cv = agent.run_generate_cv(payload.user_id, user, job, user_profiles)
    return cv


@app.get("/cv/download/{filename}")
def download_cv(filename: str):
    """Download generated CV PDF."""
    from services.cv_service import CV_OUTPUT_DIR
    path = CV_OUTPUT_DIR / filename
    if not path.exists() or not path.suffix == ".pdf":
        raise HTTPException(status_code=404, detail="File not found")
    return FileResponse(path, filename=filename, media_type="application/pdf")


# --- Profile (LinkedIn scrape or manual entry) ---
# In-memory store for structured profiles
user_profiles: Dict[str, dict] = {}


@app.post("/profile/scrape")
async def scrape_linkedin_profile(payload: LinkedInScrapeRequest):
    """Scrape a LinkedIn profile, clean it with Gemini, and return structured data."""
    try:
        raw_profile = await asyncio.to_thread(run_scrape, payload.linkedin_url)
        structured = await asyncio.to_thread(clean_profile_data, raw_profile)
        return {"status": "ok", "profile": structured}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Scraping failed: {str(e)}")


@app.post("/profile/manual")
async def submit_manual_profile(payload: ManualProfileRequest):
    """Accept manually entered profile data, clean it with Gemini, return structured data."""
    raw_data = payload.model_dump()
    structured = await asyncio.to_thread(clean_profile_data, raw_data)
    return {"status": "ok", "profile": structured}


@app.post("/profile/save/{user_id}")
def save_user_profile(user_id: str, profile: dict):
    """Save a structured profile for a user."""
    user_profiles[user_id] = profile
    # Also update the user record in supabase with enriched data
    try:
        update_data = {}
        pi = profile.get("personal_information", {})
        if pi.get("name"):
            update_data["name"] = pi["name"]
        hard_skills = profile.get("hard_skills", [])
        if isinstance(hard_skills, list) and hard_skills:
            # Flatten if nested
            flat_skills = []
            for s in hard_skills:
                if isinstance(s, str):
                    flat_skills.append(s)
                elif isinstance(s, dict):
                    flat_skills.extend(s.values() if isinstance(s, dict) else [str(s)])
            if flat_skills:
                update_data["skills"] = flat_skills
        if update_data:
            supabase.table("users").update(update_data).eq("id", user_id).execute()
    except Exception as e:
        print(f"Profile save to supabase error: {e}")
    return {"status": "ok"}


@app.get("/profile/{user_id}")
def get_user_profile(user_id: str):
    """Get the structured profile for a user."""
    profile = user_profiles.get(user_id)
    if not profile:
        raise HTTPException(status_code=404, detail="Profile not found")
    return profile


# --- Interview Prep ---
@app.post("/interview/start")
def start_interview(payload: InterviewStartRequest):
    """Start a mock interview session for a specific job."""
    user_resp = supabase.table("users").select("*").eq("id", payload.user_id).execute()
    if not user_resp.data:
        raise HTTPException(status_code=404, detail="User not found")
    user = user_resp.data[0]

    job = next((j for j in JOBS_DATA if j["id"] == payload.job_id), None)
    if not job:
        raise HTTPException(status_code=404, detail="Job not found")

    session_id = str(uuid.uuid4())
    first_question = interview_service.generate_question(user, job, [], is_first=True)

    interview_sessions[session_id] = {
        "user_id": payload.user_id,
        "job": job,
        "user": user,
        "history": [{"role": "interviewer", "content": first_question}],
        "question_count": 1,
    }

    return {"session_id": session_id, "question": first_question}


@app.post("/interview/answer")
def answer_interview(payload: InterviewAnswerRequest):
    """Submit an answer and get feedback + next question."""
    session = interview_sessions.get(payload.session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")

    session["history"].append({"role": "candidate", "content": payload.answer})

    feedback = interview_service.generate_feedback(
        session["user"],
        session["job"],
        session["history"],
    )

    session["question_count"] += 1

    # End after 5 questions
    if session["question_count"] > 5:
        return {
            "finished": True,
            "feedback": feedback,
            "question": None,
        }

    next_q = interview_service.generate_question(
        session["user"],
        session["job"],
        session["history"],
        is_first=False,
    )
    session["history"].append({"role": "interviewer", "content": next_q})

    return {
        "finished": False,
        "feedback": feedback,
        "question": next_q,
    }


# --- Apply ---
@app.post("/jobs/apply")
def apply_to_job(payload: ApplyRequest):
    """Agentic apply: orchestrates tools, browser automation, OmniParse v2 when lost."""
    user_resp = supabase.table("users").select("*").eq("id", payload.user_id).execute()
    if not user_resp.data:
        raise HTTPException(status_code=404, detail="User not found")
    user = user_resp.data[0]

    job = next((j for j in JOBS_DATA if j["id"] == payload.job_id), None)
    if not job:
        raise HTTPException(status_code=404, detail="Job not found")

    cv_data = agent.run_generate_cv(payload.user_id, user, job, user_profiles)
    result = agent.run_apply_to_job(payload.user_id, user, job, cv_data=cv_data)

    if payload.user_id in user_swipes:
        user_swipes[payload.user_id][payload.job_id] = "applied"

    result["agent_invocation_log"] = agent.get_invocation_log()
    return result


@app.get("/agent/tools")
def list_agent_tools():
    """List tools available to the MASSAR agent."""
    from services.tools import TOOL_SCHEMAS
    return {"tools": TOOL_SCHEMAS, "count": len(TOOL_SCHEMAS)}


class SmartCommentRequest(BaseModel):
    user_id: str
    person: str
    role: str
    post_topic: str
    company: Optional[str] = None


@app.post("/comment/smart")
def generate_smart_comment(payload: SmartCommentRequest):
    """Generate a smart LinkedIn comment for engagement."""
    user_resp = supabase.table("users").select("*").eq("id", payload.user_id).execute()
    if not user_resp.data:
        raise HTTPException(status_code=404, detail="User not found")
    user = user_resp.data[0]

    post_context = {
        "person": payload.person,
        "role": payload.role,
        "post_topic": payload.post_topic,
        "company": payload.company or "",
    }
    comment = smart_comment_service.generate(user, post_context)
    return {"comment": comment}
