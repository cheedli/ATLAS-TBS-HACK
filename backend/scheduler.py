import json
from pathlib import Path

from apscheduler.schedulers.background import BackgroundScheduler

from supabase_client import supabase
from firebase_service import send_push_notification
from services import NotificationAgentService
from services.ats_utils import compute_ats_score

current_index = 0
JOBS_FILE = Path(__file__).resolve().parent / "jobs.json"


def _load_jobs() -> list[dict]:
    if not JOBS_FILE.exists():
        return []
    try:
        return json.loads(JOBS_FILE.read_text(encoding="utf-8"))
    except Exception as e:
        print(f"Failed to load jobs data: {e}")
        return []


def _extract_required_skills(job: dict, max_items: int = 6) -> list[str]:
    out: list[str] = []
    for item in (job.get("skills") or []):
        section = (item.get("section") or "").lower()
        if "compétence" in section or "skill" in section:
            value = str(item.get("value") or "").strip()
            if value:
                out.append(value)
    return out[:max_items]


def _rank_jobs_for_user(user: dict, jobs: list[dict]) -> list[dict]:
    ranked: list[dict] = []
    for job in jobs:
        match_pct, matching_skills, _ = compute_ats_score(user, job)
        if match_pct < 35:
            continue
        ranked.append({
            "job": job,
            "match_pct": match_pct,
            "matching_skills": matching_skills,
        })
    ranked.sort(key=lambda x: x["match_pct"], reverse=True)
    return ranked


def send_next_notification():
    global current_index

    try:
        users_resp = supabase.table("users").select("*").execute()
        users = users_resp.data
        if not users:
            print("No users found, skipping cycle")
            return

        jobs = _load_jobs()
        if not jobs:
            print("No jobs found, skipping cycle")
            return

        print(f"\n--- Notification cycle #{current_index} ---")

        notification_agent = NotificationAgentService()
        for user in users:
            user_name = user.get("name", "Student")
            ranked = _rank_jobs_for_user(user, jobs)
            if not ranked:
                print(f"  No matched jobs for {user_name}")
                continue

            pick = ranked[current_index % len(ranked)]
            job = pick["job"]
            match_pct = pick["match_pct"]
            matching_skills = pick["matching_skills"][:5]
            requirements = _extract_required_skills(job)

            notif_type = "job_match"
            notif_context = (
                f"{job.get('company', 'A company')} is hiring for "
                f"{job.get('title', 'a role')} with a {match_pct}% profile match."
            )
            action_data = {
                "job_id": str(job.get("id", "")),
                "company": job.get("company", ""),
                "role": job.get("title", ""),
                "match_pct": match_pct,
                "url": job.get("url", ""),
                "location": job.get("location", ""),
                "requirements": requirements,
                "matching_skills": matching_skills,
            }

            tokens_resp = (
                supabase.table("fcm_tokens")
                .select("token")
                .eq("user_id", user["id"])
                .execute()
            )
            tokens = tokens_resp.data

            notif = notification_agent.generate_notification(
                user_name=user_name,
                user_profile=user,
                notif_type=notif_type,
                notif_context=notif_context,
                action_data=action_data,
            )

            title = notif.get("title", "MASSAR")
            short_message = notif.get("short_message", notif_context[:50])
            body = notif.get("body", notif_context)

            # Send push with SHORT message only
            if tokens:
                for token_row in tokens:
                    send_push_notification(
                        token=token_row["token"],
                        title=title,
                        body=short_message,  # SHORT text for push
                        data={
                            "type": notif_type,
                            "user_id": user["id"],
                            "job_id": str(job.get("id", "")),
                        },
                    )
            else:
                print(f"  No FCM tokens for {user_name}")

            # Log full data to DB
            supabase.table("notifications_log").insert({
                "user_id": user["id"],
                "type": notif_type,
                "title": title,
                "short_message": short_message,
                "message": body,
                "action_data": json.dumps(action_data) if isinstance(action_data, dict) else action_data,
            }).execute()

            print(f"  {user_name}: {title} | {short_message}")

        current_index += 1

    except Exception as e:
        print(f"Scheduler error: {e}")


def start_scheduler():
    scheduler = BackgroundScheduler()
    scheduler.add_job(send_next_notification, "interval", seconds=30, id="notif_job")
    scheduler.start()
    print("\nMASSAR Scheduler started — notifications every 30 seconds\n")
    return scheduler
