# MASSAR — AI-Powered Career Automation Platform

> **مسار** (Arabic for "pathway") — An intelligent career assistant that discovers jobs, tailors your CV, auto-applies, preps you for interviews, and keeps you engaged — all powered by Google Gemini 2.0 and a Flutter mobile app.

---

## Table of Contents

1. [Overview](#overview)
2. [Features](#features)
3. [Tech Stack](#tech-stack)
4. [Project Structure](#project-structure)
5. [Architecture](#architecture)
6. [Backend API Reference](#backend-api-reference)
7. [Database Schema](#database-schema)
8. [Mobile App Screens](#mobile-app-screens)
9. [Getting Started](#getting-started)
   - [Backend Setup](#backend-setup)
   - [Mobile App Setup](#mobile-app-setup)
10. [Environment Variables](#environment-variables)
11. [Agentic Workflows](#agentic-workflows)
12. [Localization](#localization)
13. [Contributing](#contributing)

---

## Overview

**MASSAR** is a full-stack AI career automation platform built for Tunisian students and early-career professionals. It combines:

- A **FastAPI Python backend** with agentic workflows powered by Google Gemini 2.0 Flash
- A **Flutter cross-platform mobile app** (Android, iOS, Web, Desktop)
- **Supabase** (PostgreSQL + real-time subscriptions) for persistent data
- **Firebase** (Authentication + FCM push notifications)
- **Playwright** browser automation for hands-free job applications on LinkedIn

The platform guides users from discovering job opportunities to submitting tailored applications — with AI handling the heavy lifting at every step.

---

## Features

| Feature | Description |
|---|---|
| **Job Discovery** | Scrapes LinkedIn job postings and stores them in Supabase for instant access |
| **Tinder-style Job Swiping** | Swipe right to save/apply, left to skip — on the Discover screen |
| **AI Job Matching** | ATS keyword scoring computes a % match between your profile and each job |
| **CV Tailoring** | Generates a fully customized, ATS-optimized CV (LaTeX → PDF) per job |
| **Automated Job Application** | Playwright fills out and submits LinkedIn Easy Apply forms autonomously |
| **Mock Interview Prep** | Job-specific interview questions with Gemini-powered answer feedback |
| **Career Chat Agent** | Conversational AI career advisor with Tunisian market awareness |
| **Smart Push Notifications** | Personalized job match alerts delivered via Firebase Cloud Messaging |
| **LinkedIn Profile Scraping** | Extracts your profile data (experience, education, skills) via Playwright |
| **Smart LinkedIn Comments** | Generates contextual comments for LinkedIn engagement |
| **Multi-language Support** | English, French, and Arabic (AR) localization |
| **Cross-platform App** | Single Flutter codebase targets Android, iOS, Web, macOS, Windows, Linux |

---

## Tech Stack

### Backend (Python)

| Technology | Version | Role |
|---|---|---|
| **FastAPI** | 0.115.0 | REST API framework with async support |
| **Uvicorn** | 0.30.0 | ASGI server |
| **Supabase** | 2.10.0 | PostgreSQL database & real-time client |
| **Firebase Admin SDK** | 6.6.0 | Authentication & FCM push notifications |
| **Google Generative AI** | 0.8.4 | Gemini 2.0 Flash — LLM for all AI tasks |
| **Playwright** | 1.49.0 | Headless browser for LinkedIn scraping & applying |
| **APScheduler** | 3.10.4 | Background scheduling for notification jobs |
| **Pydantic** | 2.9.0 | Data validation and serialization |
| **python-dotenv** | 1.0.1 | Environment variable management |

### Frontend (Flutter / Dart)

| Technology | Version | Role |
|---|---|---|
| **Flutter** | 3.10.7+ | Cross-platform UI framework |
| **Provider** | 6.1.2 | State management (ChangeNotifier) |
| **GoRouter** | 14.6.0 | Declarative navigation |
| **Supabase Flutter** | 2.8.0 | Real-time database subscriptions |
| **Firebase Messaging** | 15.1.0 | Push notification client |
| **Dio** | 5.7.0 | HTTP client for REST API calls |
| **flutter_markdown** | 0.7.4 | Render AI responses in chat/interview |
| **Google Fonts** | 6.2.1 | Typography |
| **shared_preferences** | 2.3.0 | Local persistent settings |
| **flutter_local_notifications** | 18.0.0 | In-app notification display |
| **intl** | 0.20.2 | Internationalization (EN/FR/AR) |

---

## Project Structure

```
ATLAS-TBS-HACK/
│
├── backend/                        # FastAPI Python backend
│   ├── main.py                     # Application entry point & all route definitions
│   ├── requirements.txt            # Python dependencies
│   ├── supabase_client.py          # Supabase client initialization
│   ├── firebase_service.py         # Firebase Admin SDK & FCM sender
│   ├── gemini_service.py           # Gemini 2.0 Flash client wrapper
│   ├── scheduler.py                # APScheduler notification job
│   ├── profile_scraper.py          # LinkedIn profile scraper (Playwright)
│   ├── linkedin_scraper.py         # LinkedIn job listing scraper
│   ├── jobs.json                   # Cached scraped jobs data
│   ├── profile.json                # Cached scraped profile data
│   ├── cv_outputs/                 # Generated PDF CVs (served for download)
│   ├── applications/               # Local application records
│   ├── browser_session/            # Playwright persistent browser profile
│   └── services/                   # Domain services & agent logic
│       ├── agent.py                # MassarAgent — main AI orchestrator
│       ├── agent_base.py           # Base agent class with tool-calling loop
│       ├── tools.py                # Tool schema definitions & registry
│       ├── cv_service.py           # CV generation pipeline
│       ├── job_match_service.py    # ATS keyword matching engine
│       ├── apply_service.py        # Job application orchestrator
│       ├── apply_automation.py     # Playwright form-filling automation
│       ├── interview_service.py    # Mock interview Q&A with Gemini
│       ├── chat_service.py         # Career chat agent service
│       ├── smart_comment_service.py # LinkedIn comment generator
│       ├── notification_agent_service.py # Push notification content generator
│       ├── ats_utils.py            # ATS scoring utility functions
│       └── omniparse_v2.py         # Document/form parsing with Gemini
│
└── mobile/                         # Flutter cross-platform application
    ├── pubspec.yaml                 # Flutter dependencies
    ├── firebase.json                # Firebase project config
    ├── lib/
    │   ├── main.dart               # App entry point (init Supabase, Firebase)
    │   ├── app.dart                # Root widget with routing & theme
    │   ├── config/
    │   │   ├── constants.dart      # API URLs, Supabase keys, Gemini key
    │   │   ├── routes.dart         # GoRouter route definitions
    │   │   └── theme.dart          # Material Design theme (light/dark)
    │   ├── models/
    │   │   ├── user_profile.dart   # User data model
    │   │   ├── chat_message.dart   # Chat message model
    │   │   └── notification_item.dart # Notification data model
    │   ├── providers/              # State management layer
    │   │   ├── user_provider.dart
    │   │   ├── chat_provider.dart
    │   │   ├── jobs_provider.dart
    │   │   ├── notification_provider.dart
    │   │   ├── onboarding_provider.dart
    │   │   └── settings_provider.dart
    │   ├── services/
    │   │   ├── supabase_service.dart         # Supabase data operations
    │   │   └── notification_service_stub.dart # Cross-platform notification handler
    │   ├── screens/
    │   │   ├── home/               # Dashboard screen
    │   │   ├── discover/           # Job card swiper
    │   │   ├── applications/       # Application history
    │   │   ├── interview/          # Mock interview
    │   │   ├── chat/               # Chat with MASSAR agent
    │   │   ├── notifications/      # Notification center
    │   │   ├── settings/           # Settings & profile
    │   │   ├── onboarding/         # Registration & login flow
    │   │   └── shell/              # Bottom navigation shell
    │   ├── widgets/                # Reusable UI components
    │   ├── l10n/                   # Localization ARB files (EN/FR/AR)
    │   └── firebase_options.dart   # Generated Firebase config
    ├── android/                    # Android-specific native code
    ├── ios/                        # iOS-specific native code (CocoaPods)
    ├── web/                        # Web platform assets & config
    ├── macos/                      # macOS platform
    ├── windows/                    # Windows platform
    ├── linux/                      # Linux platform
    ├── assets/
    │   ├── icons/                  # App icons
    │   └── images/                 # Image assets
    └── test/                       # Flutter unit and widget tests
```

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                     Flutter App                         │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │
│  │ Discover │ │   Chat   │ │Interview │ │  Apply   │  │
│  └────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘  │
│       │             │             │              │       │
│  ┌────▼─────────────▼─────────────▼──────────────▼───┐  │
│  │               Provider / State Layer               │  │
│  └────────────────────┬──────────────────────────────┘  │
│                        │  Dio HTTP                       │
└────────────────────────┼────────────────────────────────┘
                         │
          ┌──────────────▼──────────────┐
          │       FastAPI Backend        │
          │  ┌───────────────────────┐  │
          │  │    MassarAgent        │  │
          │  │  (Gemini 2.0 Flash)   │  │
          │  └──────────┬────────────┘  │
          │             │               │
          │  ┌──────────▼────────────┐  │
          │  │    Service Layer      │  │
          │  │ CV │ Apply │ Interview│  │
          │  │ Chat│ Match │ Notify  │  │
          │  └──────────┬────────────┘  │
          │             │               │
          │  ┌──────────▼────────────┐  │
          │  │     Playwright        │  │
          │  │  (Browser Automation) │  │
          │  └───────────────────────┘  │
          └──────────────┬──────────────┘
                         │
          ┌──────────────▼──────────────┐
          │          Supabase           │
          │     (PostgreSQL + RT)        │
          └─────────────────────────────┘
                         │
          ┌──────────────▼──────────────┐
          │          Firebase           │
          │    (Auth + FCM Push)        │
          └─────────────────────────────┘
```

**Data flow for a job application:**
1. User swipes right on a job card (Flutter Discover screen)
2. App calls `POST /jobs/apply` on the FastAPI backend
3. `apply_service.py` invokes `MassarAgent` which orchestrates tool calls:
   - Fetches user profile & job description
   - Generates a tailored cover letter (Gemini)
   - Calls `apply_automation.py` to launch Playwright
4. Playwright authenticates with LinkedIn and fills the Easy Apply form
5. Application record is saved to Supabase
6. FCM push notification confirms submission to the user's device

---

## Backend API Reference

All endpoints are served by FastAPI on `http://localhost:8000`.

### Health

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/health` | Service health check |

### Users

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/users` | Create a new user account |
| `GET` | `/users/{user_id}` | Retrieve user profile |
| `POST` | `/fcm-token` | Register a Firebase device token |

### Jobs

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/jobs` | List all scraped job postings |
| `POST` | `/jobs/swipe` | Record a swipe action (left or right) |
| `GET` | `/jobs/accepted/{user_id}` | List jobs swiped right by user |
| `GET` | `/jobs/match/{user_id}/{job_id}` | Get ATS match score for a job |
| `POST` | `/jobs/apply` | Trigger automated application submission |

### Profile

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/profile/scrape` | Scrape LinkedIn profile via Playwright |
| `POST` | `/profile/manual` | Submit profile data manually |
| `POST` | `/profile/save/{user_id}` | Persist structured profile to Supabase |
| `GET` | `/profile/{user_id}` | Retrieve user's stored profile |

### CV

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/cv/generate` | Generate a tailored CV PDF for a specific job |
| `GET` | `/cv/download/{filename}` | Download a generated CV PDF |

### Chat

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/chat` | Send a message to the MASSAR career agent |
| `GET` | `/chat/{user_id}` | Retrieve full chat history |

### Interview

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/interview/start` | Begin a mock interview session |
| `POST` | `/interview/answer` | Submit an answer; receive feedback + next question |

### Notifications

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/notifications/{user_id}` | Get user's notification log |
| `POST` | `/notifications/{notification_id}/read` | Mark a notification as read |

### Agent & Extras

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/agent/tools` | List all available agent tools |
| `POST` | `/comment/smart` | Generate a smart LinkedIn comment |

---

## Database Schema

Tables managed in **Supabase (PostgreSQL)**:

### `users`
| Column | Type | Description |
|---|---|---|
| `id` | uuid | Primary key |
| `name` | text | Full name |
| `email` | text | Email address |
| `university` | text | University name |
| `field` | text | Field of study |
| `goal` | text | Career goal |
| `skills` | text[] | Array of skills |
| `timeline` | text | Job search timeline |
| `preference` | text | Job type preference |
| `created_at` | timestamptz | Record creation time |

### `fcm_tokens`
| Column | Type | Description |
|---|---|---|
| `id` | uuid | Primary key |
| `user_id` | uuid | FK → users.id |
| `token` | text | Firebase device token |
| `platform` | text | `android` / `ios` / `web` |

### `chat_history`
| Column | Type | Description |
|---|---|---|
| `id` | uuid | Primary key |
| `user_id` | uuid | FK → users.id |
| `role` | text | `user` or `assistant` |
| `content` | text | Message text |
| `created_at` | timestamptz | Message timestamp |

### `notifications_log`
| Column | Type | Description |
|---|---|---|
| `id` | uuid | Primary key |
| `user_id` | uuid | FK → users.id |
| `type` | text | Notification category |
| `title` | text | Notification title |
| `body` | text | Notification body |
| `sent_at` | timestamptz | When notification was sent |
| `read` | boolean | Read/unread status |

### `applications`
| Column | Type | Description |
|---|---|---|
| `id` | uuid | Primary key |
| `user_id` | uuid | FK → users.id |
| `job_id` | text | External job identifier |
| `job_title` | text | Job title |
| `company` | text | Company name |
| `status` | text | `pending` / `submitted` / `failed` |

---

## Mobile App Screens

| Screen | Route | Description |
|---|---|---|
| **Onboarding** | `/onboarding` | Registration: name, university, field, skills, goal |
| **Home** | `/home` | Dashboard showing job count, skills, recent notifications |
| **Discover** | `/discover` | Tinder-style job card swiper — swipe to apply or skip |
| **Applications** | `/applications` | History of submitted job applications |
| **Interview** | `/interview` | Mock interview prep with AI-generated Q&A and feedback |
| **Chat** | `/chat` | Conversational career advisor (MASSAR agent) |
| **Notifications** | `/notifications` | Notification center with read/unread tracking |
| **Settings** | `/settings` | User profile, language (EN/FR/AR), theme (light/dark) |

---

## Getting Started

### Prerequisites

- Python 3.11+
- Flutter SDK 3.10.7+
- A Supabase project (free tier works)
- A Firebase project with FCM enabled
- A Google Cloud project with Gemini API enabled

---

### Backend Setup

```bash
# 1. Navigate to the backend directory
cd backend

# 2. Create and activate a virtual environment
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# 3. Install Python dependencies
pip install -r requirements.txt

# 4. Install Playwright browsers
playwright install chromium

# 5. Copy and configure environment variables
cp .env.example .env
# Edit .env with your keys (see Environment Variables section)

# 6. Place your Firebase service account key
# Download from Firebase Console → Project Settings → Service Accounts
# Save as: backend/firebase-service-account.json

# 7. Start the FastAPI server
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The API will be available at `http://localhost:8000`.
Interactive docs at `http://localhost:8000/docs`.

---

### Mobile App Setup

```bash
# 1. Navigate to the mobile directory
cd mobile

# 2. Install Flutter dependencies
flutter pub get

# 3. Configure Firebase
# Install FlutterFire CLI if needed:
dart pub global activate flutterfire_cli

# Run FlutterFire configuration:
flutterfire configure

# 4. Update API URL in lib/config/constants.dart
# Change backendUrl to your backend's IP/hostname

# 5. Run the app
flutter run                  # Default device
flutter run -d android       # Android
flutter run -d ios           # iOS (macOS required)
flutter run -d chrome        # Web
```

---

## Environment Variables

Create a `.env` file in the `backend/` directory:

```env
# Supabase
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_KEY=your-supabase-anon-or-service-role-key

# Google Gemini
GEMINI_API_KEY=your-gemini-api-key

# LinkedIn Credentials (for scraping & applying)
LINKEDIN_EMAIL=your-linkedin-email
LINKEDIN_PASSWORD=your-linkedin-password

# Firebase (path to service account JSON)
FIREBASE_CREDENTIALS_PATH=./firebase-service-account.json
```

> **Security note:** Never commit `.env` or `firebase-service-account.json` to version control. They are listed in `.gitignore`.

The Flutter app's keys are in `mobile/lib/config/constants.dart`. For production, move them to environment-injected build configuration or a secrets manager.

---

## Agentic Workflows

MASSAR uses a **tool-calling agent loop** powered by Gemini 2.0 Flash. The `MassarAgent` in `backend/services/agent.py` implements the following pattern:

```
User Request
     │
     ▼
MassarAgent (Gemini 2.0 Flash)
     │
     ├── decides which tool to call
     │
     ▼
Tool Execution (cv_service, apply_automation, job_match, etc.)
     │
     ├── result returned to agent
     │
     ▼
Agent evaluates result → calls next tool OR returns final response
```

### Available Agent Tools

| Tool | Description |
|---|---|
| `parse_form` | Uses OmniParse v2 to extract form structure from job posting |
| `fill_form` | Playwright automation to fill detected form fields |
| `generate_cover_letter` | Gemini-powered personalized cover letter generation |
| `compute_ats_score` | Keyword-based ATS match scoring |
| `scrape_profile` | LinkedIn profile data extraction |
| `generate_cv` | LaTeX CV compilation pipeline |
| `send_notification` | Firebase FCM push notification dispatch |
| `fetch_jobs` | Retrieve latest job listings from Supabase |

### Scheduler

`backend/scheduler.py` runs an APScheduler job that:
1. Fetches all active users from Supabase
2. Gets recently scraped jobs
3. Computes ATS match scores per user-job pair
4. Sends personalized FCM notifications for matches above 35%

---

## Localization

The Flutter app supports **3 languages**:

| Language | Code | Status |
|---|---|---|
| English | `en` | Default |
| French | `fr` | Supported |
| Arabic | `ar` | Supported (RTL) |

ARB files are located in `mobile/lib/l10n/`. Language can be changed in the **Settings** screen and persists via `shared_preferences`.

---

## Contributing

This project was built as a hackathon submission for **ATLAS TBS Hack**. Contributions are welcome for extending features, fixing bugs, or improving documentation.

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m "feat: add your feature"`
4. Push to the branch: `git push origin feature/your-feature`
5. Open a Pull Request

---

## License

This project is open source and available under the [MIT License](LICENSE).

---
