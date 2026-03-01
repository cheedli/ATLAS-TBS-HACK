"""MASSAR agent — orchestrates tool use to achieve career automation goals."""

from __future__ import annotations

import json
import os
import uuid
from dataclasses import dataclass, field
from datetime import datetime
from enum import Enum
from pathlib import Path
from typing import Any

import google.generativeai as genai
from dotenv import load_dotenv

from .tools import TOOL_SCHEMAS, ToolRegistry, ToolInvocation, create_tool_registry

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


class AgentGoal(str, Enum):
    """Goals the agent can pursue."""

    APPLY_TO_JOB = "apply_to_job"
    MATCH_JOB = "match_job"
    GENERATE_CV = "generate_cv"
    CHAT = "chat"
    PARSE_AND_DISAMBIGUATE = "parse_and_disambiguate"


@dataclass
class AgentState:
    """Agent execution state."""

    goal: AgentGoal
    context: dict
    tool_invocations: list[ToolInvocation] = field(default_factory=list)
    plan: list[str] = field(default_factory=list)
    current_step: int = 0
    completed: bool = False
    result: Any = None


class MassarAgent:
    """
    Agentic system that plans, selects tools, and executes to achieve career goals.
    Uses the tool registry to interact with the environment (OmniParse v2, browser, etc.).
    """

    def __init__(
        self,
        tool_registry: ToolRegistry | None = None,
        cv_service=None,
        job_match_service=None,
    ):
        self.registry = tool_registry or ToolRegistry()
        self._cv_service = cv_service
        self._job_match_service = job_match_service
        self._invocation_log: list[dict] = []

    def _log_invocation(self, tool: str, args: dict, result: Any, success: bool) -> None:
        """Log tool invocation for audit and observability."""
        self._invocation_log.append({
            "timestamp": datetime.utcnow().isoformat(),
            "tool": tool,
            "args": {k: str(v)[:50] for k, v in args.items()},
            "success": success,
            "result_type": type(result).__name__,
        })

    def _decide_tool(self, goal: str, context: str, available_tools: list[str]) -> dict | None:
        """Use Gemini to decide which tool to invoke next."""
        tools_desc = "\n".join(f"- {t}" for t in available_tools)
        prompt = f"""You are the MASSAR agent orchestrator. Given the goal and context, decide the next tool to execute.

Goal: {goal}
Context: {context}

Available tools: {tools_desc}

Respond with ONLY valid JSON:
{{"tool": "tool_name", "reason": "brief reason", "args": {{"arg1": "value1"}}}}

If no tool is needed, respond: {{"tool": null, "reason": "goal achieved"}}"""

        try:
            response = MODEL.generate_content(prompt)
            text = response.text.strip()
            if text.startswith("```"):
                text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
            data = json.loads(text)
            if data.get("tool"):
                return data
            return None
        except Exception:
            return None

    def run_apply_to_job(
        self,
        user_id: str,
        user_profile: dict,
        job: dict,
        cv_data: dict | None = None,
        run_browser: bool = True,
    ) -> dict:
        """
        Agentic apply: orchestrate tools (cover note, CV, browser automation) and execute.
        """
        from .apply_service import ApplyService

        self._invocation_log.clear()
        self._log_invocation("plan", {"goal": "apply_to_job", "job": job.get("title")}, "invoking apply pipeline", True)

        apply_svc = ApplyService()
        result = apply_svc.apply(
            user_id=user_id,
            user_profile=user_profile,
            job=job,
            cv_data=cv_data,
            run_browser=run_browser,
        )

        self._log_invocation("apply_complete", {"application_id": result.get("application_id")}, result.get("message"), True)
        if result.get("automation_success"):
            self._log_invocation("browser_submit", {"job": job.get("company")}, "submitted", True)
        if result.get("omniparse_invocations"):
            self._log_invocation("omniparse_v2", {"count": len(result["omniparse_invocations"])}, "disambiguation used", True)

        return result

    def run_compute_match(
        self,
        user_profile: dict,
        job: dict,
        structured_profile: dict | None = None,
    ) -> dict:
        """Agentic job match: compute ATS score, optionally use OmniParse when ambiguous."""
        if not self._job_match_service:
            from .job_match_service import JobMatchService
            self._job_match_service = JobMatchService()
        return self._job_match_service.compute_match(user_profile, job, structured_profile)

    def run_generate_cv(
        self,
        user_id: str,
        user_profile: dict,
        job: dict,
        user_profiles: dict | None = None,
    ) -> dict:
        """Agentic CV generation: ATS scoring, OmniParse when sparse, LaTeX, PDF."""
        if not self._cv_service:
            from .cv_service import CVService
            self._cv_service = CVService(user_profiles=user_profiles or {})
        return self._cv_service.generate(user_id, user_profile, job)

    def get_invocation_log(self) -> list[dict]:
        """Return audit log of tool invocations."""
        return list(self._invocation_log)


def get_agent(
    cv_service=None,
    job_match_service=None,
    user_profiles: dict | None = None,
) -> MassarAgent:
    """Factory for the MASSAR agent with services wired."""
    from . import omniparse_v2

    reg = create_tool_registry(
        cv_service=cv_service,
        job_match_service=job_match_service,
        omniparse=omniparse_v2,
    )
    return MassarAgent(
        tool_registry=reg,
        cv_service=cv_service,
        job_match_service=job_match_service,
    )
