"""Base agent with Gemini tool-calling support."""

import os
import json
import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
MODEL = genai.GenerativeModel("gemini-2.0-flash")


def _parse_json_from_response(text: str) -> dict | list | None:
    """Extract JSON from model response, handling markdown code blocks."""
    text = text.strip()
    if text.startswith("```"):
        text = text.split("\n", 1)[1].rsplit("```", 1)[0].strip()
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        return None


def call_model_with_tools(
    system_prompt: str,
    user_message: str,
    tools: list,
    history: list | None = None,
) -> str:
    """
    Call Gemini with tool definitions. If the model returns a tool call,
    execute it and return the result. For simple text responses, return as-is.
    """
    contents = [{"role": "user", "parts": [{"text": system_prompt}]}]
    if history:
        for msg in history[-10:]:
            role = "user" if msg.get("role") == "user" else "model"
            contents.append({"role": role, "parts": [{"text": msg.get("content", "")}]})
    contents.append({"role": "user", "parts": [{"text": user_message}]})

    # Gemini 2.0 Flash supports tools via generate_content with tools parameter
    generation_config = genai.types.GenerationConfig(
        temperature=0.7,
        max_output_tokens=2048,
    )

    try:
        response = MODEL.generate_content(
            contents,
            generation_config=generation_config,
            tools=tools if tools else None,
        )

        # Check for function call in response
        if response.candidates and response.candidates[0].content.parts:
            for part in response.candidates[0].content.parts:
                if hasattr(part, "function_call") and part.function_call:
                    fc = part.function_call
                    return json.dumps({"tool": fc.name, "args": dict(fc.args)})

        return response.text or ""
    except Exception as e:
        print(f"Model call error: {e}")
        raise
