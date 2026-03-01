"""MASSAR agent tools — executable capabilities the agent invokes to interact with the environment."""

from __future__ import annotations

import json
from dataclasses import dataclass, field
from enum import Enum
from pathlib import Path
from typing import Any, Callable

# Tool schemas for agentic orchestration
TOOL_SCHEMAS = [
    {
        "name": "omniparse_form",
        "description": "Parse unstructured form/page content into structured field definitions. Use when form structure is unclear or standard selectors fail.",
        "parameters": {
            "type": "object",
            "properties": {
                "page_text": {"type": "string", "description": "Raw text content from the page or modal"},
                "context": {"type": "string", "description": "Context hint e.g. 'LinkedIn Easy Apply form'"},
            },
            "required": ["page_text"],
        },
    },
    {
        "name": "omniparse_choices",
        "description": "Disambiguate multiple options (buttons, links, dropdown items) and recommend which to select. Use when multiple choices exist and the correct one is unclear.",
        "parameters": {
            "type": "object",
            "properties": {
                "raw_options": {"type": "string", "description": "Raw text containing the options"},
                "question": {"type": "string", "description": "What we are trying to choose e.g. 'Find Apply button'"},
            },
            "required": ["raw_options"],
        },
    },
    {
        "name": "omniparse_job",
        "description": "Extract structured requirements from a job description. Use when job has sparse skills or ambiguous requirements.",
        "parameters": {
            "type": "object",
            "properties": {
                "job_text": {"type": "string", "description": "Job description or posting text"},
            },
            "required": ["job_text"],
        },
    },
    {
        "name": "browser_navigate",
        "description": "Navigate the browser to a URL. Use to open job pages or application sites.",
        "parameters": {
            "type": "object",
            "properties": {
                "url": {"type": "string", "description": "URL to navigate to"},
            },
            "required": ["url"],
        },
    },
    {
        "name": "browser_click",
        "description": "Click an element by text or selector. Use for Apply, Submit, Next buttons.",
        "parameters": {
            "type": "object",
            "properties": {
                "text": {"type": "string", "description": "Button/link text to click"},
                "selector": {"type": "string", "description": "Optional CSS selector"},
            },
        },
    },
    {
        "name": "browser_fill",
        "description": "Fill a form field with a value.",
        "parameters": {
            "type": "object",
            "properties": {
                "field_label": {"type": "string", "description": "Label or placeholder of the field"},
                "value": {"type": "string", "description": "Value to fill"},
            },
            "required": ["field_label", "value"],
        },
    },
    {
        "name": "browser_upload_file",
        "description": "Upload a file to a file input (e.g. resume PDF).",
        "parameters": {
            "type": "object",
            "properties": {
                "file_path": {"type": "string", "description": "Absolute path to the file"},
            },
            "required": ["file_path"],
        },
    },
    {
        "name": "generate_cover_note",
        "description": "Generate a personalized cover note for a job application.",
        "parameters": {
            "type": "object",
            "properties": {
                "user_profile": {"type": "object"},
                "job": {"type": "object"},
                "cv_summary": {"type": "string"},
            },
            "required": ["user_profile", "job"],
        },
    },
    {
        "name": "generate_cv_tailored",
        "description": "Generate a tailored CV for a specific job with ATS scoring.",
        "parameters": {
            "type": "object",
            "properties": {
                "user_id": {"type": "string"},
                "user_profile": {"type": "object"},
                "job": {"type": "object"},
            },
            "required": ["user_id", "user_profile", "job"],
        },
    },
    {
        "name": "compute_job_match",
        "description": "Compute ATS-based match score between user profile and job.",
        "parameters": {
            "type": "object",
            "properties": {
                "user_profile": {"type": "object"},
                "job": {"type": "object"},
                "structured_profile": {"type": "object"},
            },
            "required": ["user_profile", "job"],
        },
    },
]


@dataclass
class ToolInvocation:
    """Record of a tool invocation."""

    tool_name: str
    arguments: dict
    result: Any
    success: bool
    error: str | None = None


class ToolRegistry:
    """Registry of executable tools. The agent resolves tool names to implementations."""

    def __init__(self):
        self._handlers: dict[str, Callable[..., Any]] = {}
        self._invocations: list[ToolInvocation] = []

    def register(self, name: str, handler: Callable[..., Any]) -> None:
        self._handlers[name] = handler

    def execute(self, name: str, **kwargs: Any) -> Any:
        """Execute a tool by name. Records invocation for audit."""
        if name not in self._handlers:
            inv = ToolInvocation(name, kwargs, None, False, error=f"Unknown tool: {name}")
            self._invocations.append(inv)
            return {"error": inv.error}

        try:
            result = self._handlers[name](**kwargs)
            inv = ToolInvocation(name, kwargs, result, True)
            self._invocations.append(inv)
            return result
        except Exception as e:
            inv = ToolInvocation(name, kwargs, None, False, error=str(e))
            self._invocations.append(inv)
            raise

    def get_invocations(self) -> list[ToolInvocation]:
        return list(self._invocations)

    def clear_invocations(self) -> None:
        self._invocations.clear()


def create_tool_registry(
    cv_service=None,
    job_match_service=None,
    apply_automation_run=None,
    omniparse=None,
) -> ToolRegistry:
    """Create a registry with all tools wired to their implementations."""
    reg = ToolRegistry()

    if omniparse:
        reg.register("omniparse_form", lambda page_text, context="": omniparse.parse_form_structure(page_text, context))
        reg.register("omniparse_choices", lambda raw_options, question="": omniparse.parse_choice_options(raw_options, question))
        reg.register("omniparse_job", lambda job_text: omniparse.parse_job_requirements(job_text))

    if cv_service:
        reg.register(
            "generate_cv_tailored",
            lambda user_id, user_profile, job: cv_service.generate(user_id, user_profile, job),
        )

    if job_match_service:
        reg.register(
            "compute_job_match",
            lambda user_profile, job, structured_profile=None: job_match_service.compute_match(
                user_profile, job, structured_profile
            ),
        )

    return reg
