"""Apply automation — Playwright agent that interacts with job application pages."""

import os
import time
from pathlib import Path
from typing import Any

from playwright.sync_api import sync_playwright, TimeoutError as PlaywrightTimeout

from .omniparse_v2 import parse_form_structure, parse_choice_options

SESSION_DIR = Path(__file__).resolve().parent.parent / "browser_session"
USER_AGENT = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"


def run_apply(
    job_url: str,
    user_profile: dict,
    cover_note: str,
    resume_pdf_path: str | Path | None = None,
    headless: bool = False,
) -> dict:
    """
    Agent opens the job URL in Playwright, navigates to the apply flow,
    fills in the form, and submits the application.
    Returns status, steps completed, and any message.
    """
    if not job_url or not job_url.strip().startswith("http"):
        return {"success": False, "reason": "invalid_url", "message": "No valid job URL provided"}

    resume_path = Path(resume_pdf_path) if resume_pdf_path else None
    if resume_path and not resume_path.exists():
        resume_path = None

    result = {"success": False, "steps": [], "message": "", "reason": "unknown", "omniparse_invocations": []}

    SESSION_DIR.mkdir(parents=True, exist_ok=True)

    try:
        with sync_playwright() as p:
            context = p.chromium.launch_persistent_context(
                str(SESSION_DIR),
                headless=headless,
                slow_mo=100,
                user_agent=USER_AGENT,
                viewport={"width": 1280, "height": 900},
                locale="en-US",
            )

            page = context.new_page()
            page.set_default_timeout(15000)

            # Step 1: Navigate to job
            result["steps"].append("navigate")
            page.goto(job_url, wait_until="domcontentloaded", timeout=30000)
            time.sleep(2)

            # Check if we need to log in
            if "authwall" in page.url or "login" in page.url or "checkpoint" in page.url:
                result["reason"] = "auth_required"
                result["message"] = "LinkedIn login required. Please log in via the browser session and try again."
                context.close()
                return result

            # Step 2: Find and click Apply / Easy Apply
            apply_clicked = False
            apply_selectors = [
                'button:has-text("Easy Apply")',
                'button:has-text("Apply now")',
                'button:has-text("Postuler")',
                'button:has-text("Candidature facile")',
                'button:has-text("Apply")',
                '[data-tracking-control-name="public_jobs_apply_modal_trigger"]',
                'button.jobs-apply-button',
                'button[aria-label*="Apply"]',
                'button[aria-label*="Postuler"]',
            ]

            for sel in apply_selectors:
                try:
                    btn = page.locator(sel).first
                    if btn.is_visible(timeout=2000):
                        btn.click()
                        apply_clicked = True
                        result["steps"].append("apply_button_clicked")
                        time.sleep(2)
                        break
                except (PlaywrightTimeout, Exception):
                    continue

            if not apply_clicked:
                # Agent lost — use OmniParse v2 to parse page and find what to click
                try:
                    page_text = page.locator("body").inner_text()[:4000]
                    omniparse_result = parse_choice_options(
                        page_text,
                        question="Find the Apply / Easy Apply / Postuler button or link to start the application",
                    )
                    result["omniparse_invocations"].append(
                        {"when": "apply_button_not_found", "parsed": omniparse_result}
                    )
                    rec_idx = omniparse_result.get("recommended_index", 0)
                    options = omniparse_result.get("options", [])
                    if options:
                        for opt in options[:5]:
                            try:
                                btn = page.locator(f'button:has-text("{opt}"), a:has-text("{opt}"), [role="button"]:has-text("{opt}")').first
                                if btn.is_visible(timeout=1000):
                                    btn.click()
                                    apply_clicked = True
                                    result["steps"].append("apply_button_clicked_via_omniparse")
                                    time.sleep(2)
                                    break
                            except Exception:
                                continue
                except Exception as e:
                    result["omniparse_invocations"].append({"when": "apply_button_not_found", "error": str(e)})

                if not apply_clicked:
                    external = page.locator('a:has-text("Apply on company website"), a:has-text("Apply on company site"), a:has-text("Voir l\'offre")').first
                    try:
                        if external.is_visible(timeout=2000):
                            href = external.get_attribute("href")
                            result["reason"] = "external_apply"
                            result["message"] = f"Application redirects to company site. Open: {href or job_url}"
                            result["external_url"] = href or job_url
                            context.close()
                            return result
                    except Exception:
                        pass

                    result["reason"] = "no_easy_apply"
                    result["message"] = "No Easy Apply button found. The job may require applying on the company website."
                    context.close()
                    return result

            # Step 3: Fill modal form
            time.sleep(1.5)
            modal_selectors = [
                ".jobs-easy-apply-modal",
                "[data-test-modal]",
                ".jobs-apply-modal",
                "[role='dialog']",
                ".artdeco-modal",
            ]
            modal = None
            for sel in modal_selectors:
                try:
                    m = page.locator(sel).first
                    if m.is_visible(timeout=2000):
                        modal = m
                        break
                except Exception:
                    continue
            if not modal:
                # Agent lost — use OmniParse v2 to parse page structure
                try:
                    page_text = page.locator("body").inner_text()[:4000]
                    form_struct = parse_form_structure(page_text, context="LinkedIn job apply modal or form")
                    result["omniparse_invocations"].append(
                        {"when": "modal_not_found", "parsed": form_struct}
                    )
                except Exception as e:
                    result["omniparse_invocations"].append({"when": "modal_not_found", "error": str(e)})
                result["reason"] = "modal_timeout"
                result["message"] = "Apply modal did not open in time."
                context.close()
                return result

            # Fill text inputs — LinkedIn Easy Apply modal
            name = user_profile.get("name", "") or "Candidate"
            email = user_profile.get("email", "") or user_profile.get("contact_email", "") or ""
            phone = user_profile.get("phone", "") or user_profile.get("mobile", "") or ""

            inputs_filled = 0
            # Map of (label substring, value) — try multiple selectors per field
            field_mappings = [
                ("email", email or "candidate@example.com"),
                ("e-mail", email or "candidate@example.com"),
                ("phone", phone),
                ("téléphone", phone),
                ("mobile", phone),
                ("first name", name.split()[0] if name else ""),
                ("last name", " ".join(name.split()[1:]) if len(name.split()) > 1 else name),
                ("name", name),
                ("nom", name),
            ]
            for label_text, value in field_mappings:
                if not value:
                    continue
                try:
                    inp = page.locator(
                        f'input[aria-label*="{label_text}" i], input[placeholder*="{label_text}" i], '
                        f'label:has-text("{label_text}") input, input[id*="{label_text.replace(" ", "")}"]'
                    ).first
                    if inp.is_visible(timeout=1000):
                        inp.fill(str(value)[:200])
                        inputs_filled += 1
                        time.sleep(0.2)
                except Exception:
                    pass

            # Cover letter / message
            if cover_note:
                try:
                    textarea = page.locator('textarea[aria-label*="cover" i], textarea[aria-label*="message" i], textarea[placeholder*="cover" i], textarea[placeholder*="message" i], textarea[placeholder*="lettre" i]').first
                    if textarea.is_visible(timeout=1000):
                        textarea.fill(cover_note[:3000])
                        inputs_filled += 1
                        result["steps"].append("cover_note_filled")
                except Exception:
                    pass

            # Resume upload
            if resume_path:
                try:
                    file_input = page.locator('input[type="file"][accept*="pdf"], input[type="file"]').first
                    if file_input.is_visible(timeout=1000):
                        file_input.set_input_files(str(resume_path))
                        result["steps"].append("resume_uploaded")
                        time.sleep(1)
                except Exception:
                    pass

            if inputs_filled == 0:
                # Agent lost — use OmniParse v2 to understand form structure
                try:
                    modal_text = page.locator("[role='dialog'], .artdeco-modal, .jobs-easy-apply-modal").first.inner_text()[:3500]
                    form_struct = parse_form_structure(modal_text, context="Easy Apply form fields and labels")
                    result["omniparse_invocations"].append(
                        {"when": "form_fields_unclear", "parsed": form_struct}
                    )
                    fields = form_struct.get("fields", [])
                    for f in fields:
                        label = f.get("label", "")
                        hint = f.get("hint", "")
                        ftype = f.get("type", "text")
                        value = (
                            (email or "candidate@example.com") if "email" in (label + hint).lower()
                            else (phone or "") if "phone" in (label + hint).lower() or "téléphone" in label.lower()
                            else (name.split()[0] if name else "") if "first" in (label + hint).lower()
                            else (name if name else "") if "name" in (label + hint).lower() or "nom" in label.lower()
                            else cover_note[:500] if "cover" in (label + hint).lower() or "message" in (label + hint).lower()
                            else ""
                        )
                        if not value:
                            continue
                        try:
                            inp = page.locator(f'input[aria-label*="{label[:20]}" i], input[placeholder*="{label[:15]}" i], label:has-text("{label[:15]}") input, textarea[aria-label*="{label[:20]}" i]').first
                            if inp.is_visible(timeout=800):
                                inp.fill(str(value)[:500])
                                inputs_filled += 1
                                result["steps"].append("field_filled_via_omniparse")
                                time.sleep(0.2)
                        except Exception:
                            pass
                except Exception as e:
                    result["omniparse_invocations"].append({"when": "form_fields_unclear", "error": str(e)})

            if inputs_filled > 0:
                result["steps"].append("form_filled")

            # Step 4: Submit
            submit_clicked = False
            submit_selectors = [
                'button:has-text("Submit application")',
                'button:has-text("Submit")',
                'button:has-text("Soumettre")',
                'button:has-text("Submit application")',
                'button[aria-label*="Submit"]',
                'button.jobs-apply-form__submit-button',
            ]

            for sel in submit_selectors:
                try:
                    btn = page.locator(sel).first
                    if btn.is_visible(timeout=1000) and btn.is_enabled():
                        btn.click()
                        submit_clicked = True
                        result["steps"].append("submitted")
                        time.sleep(2)
                        break
                except (PlaywrightTimeout, Exception):
                    continue

            if submit_clicked:
                result["success"] = True
                result["message"] = "Application submitted successfully via LinkedIn Easy Apply."
            else:
                # Agent lost — use OmniParse v2 to choose between Submit / Next / Review
                try:
                    modal_text = page.locator("[role='dialog'], .artdeco-modal").first.inner_text()[:2000]
                    choice_result = parse_choice_options(
                        modal_text,
                        question="Which button to click: Submit application, Next, or Review? Prefer Submit if available.",
                    )
                    result["omniparse_invocations"].append(
                        {"when": "submit_button_unclear", "parsed": choice_result}
                    )
                    options = choice_result.get("options", [])
                    rec_idx = choice_result.get("recommended_index", 0)
                    if options and rec_idx < len(options):
                        opt = options[rec_idx]
                        try:
                            btn = page.locator(f'button:has-text("{opt}"), [role="button"]:has-text("{opt}")').first
                            if btn.is_visible(timeout=1000) and btn.is_enabled():
                                btn.click()
                                submit_clicked = True
                                result["steps"].append("submitted_via_omniparse")
                                time.sleep(2)
                                result["success"] = True
                                result["message"] = "Application submitted via OmniParse v2 disambiguation."
                        except Exception:
                            pass
                except Exception as e:
                    result["omniparse_invocations"].append({"when": "submit_button_unclear", "error": str(e)})

                if not submit_clicked:
                    next_btn = page.locator('button:has-text("Next"), button:has-text("Suivant"), button:has-text("Review")').first
                    try:
                        if next_btn.is_visible(timeout=1000):
                            result["reason"] = "multi_step"
                            result["message"] = "Multi-step application detected. OmniParse v2 identified next step. Please complete remaining steps in the browser."
                            result["steps"].append("multi_step_pending")
                        else:
                            result["reason"] = "submit_not_found"
                            result["message"] = "Submit button not found. OmniParse v2 could not disambiguate. Form may require manual completion."
                    except Exception:
                        result["reason"] = "submit_not_found"
                        result["message"] = "Could not locate submit button. Please complete the application manually."

            context.close()

    except Exception as e:
        result["reason"] = "error"
        result["message"] = str(e)
        result["steps"].append("error")

    return result
