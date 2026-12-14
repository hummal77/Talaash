"""AI Coach: explains the analysis in friendly English and Urdu.

Uses a hosted LLM when a key is set (Groq first, then Gemini).
Without a key, or if the API fails, it falls back to built-in templates,
so the demo never breaks.
"""
from __future__ import annotations

import json
import os

import httpx

SYSTEM = (
    "You are Talaash Coach, a kind and experienced fast-bowling coach in Pakistan. "
    "You speak to young players from small towns. Use short, simple sentences. "
    "Only talk about the measurements you are given; never invent numbers or promise speed gains. "
    "Reply with JSON only: {\"summary_en\": str, \"summary_ur\": str, \"tips_en\": [str, str, str], "
    "\"tips_ur\": [str, str, str]}. Urdu must be in Urdu script. Each tip is one sentence."
)


def _prompt(name: str, age, result: dict) -> str:
    lines = [f"Player: {name or 'Player'}, age {age or 'unknown'}.",
             f"Talent score: {result['talent_score']}/100 ({result['tier']['label']}).", "Sub-scores:"]
    for s in result["sub_scores"]:
        if s["score"] is None:
            continue
        lines.append(f"- {s['name']}: {s['score']}/100 (measured {s['display']})")
    lines.append("Problems found:")
    for f in result["faults"] or [{"text": "No major problems."}]:
        lines.append(f"- {f['text']}")
    return "\n".join(lines)


def _call_groq(prompt: str) -> dict | None:
    key = os.getenv("GROQ_API_KEY")
    if not key:
        return None
    r = httpx.post(
        "https://api.groq.com/openai/v1/chat/completions",
        headers={"Authorization": f"Bearer {key}"},
        json={"model": os.getenv("GROQ_MODEL", "llama-3.1-8b-instant"),
              "messages": [{"role": "system", "content": SYSTEM}, {"role": "user", "content": prompt}],
              "temperature": 0.4, "response_format": {"type": "json_object"}},
        timeout=30,
    )
    r.raise_for_status()
    return json.loads(r.json()["choices"][0]["message"]["content"])


def _call_gemini(prompt: str) -> dict | None:
    key = os.getenv("GEMINI_API_KEY")
    if not key:
        return None
    model = os.getenv("GEMINI_MODEL", "gemini-2.0-flash")
    r = httpx.post(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        params={"key": key},
        json={"systemInstruction": {"parts": [{"text": SYSTEM}]},
              "contents": [{"parts": [{"text": prompt}]}],
              "generationConfig": {"responseMimeType": "application/json", "temperature": 0.4}},
        timeout=30,
    )
    r.raise_for_status()
    return json.loads(r.json()["candidates"][0]["content"]["parts"][0]["text"])


def _template(name: str, result: dict) -> dict:
    s, t = result["talent_score"], result["tier"]
    good = [x for x in result["sub_scores"] if x["status"] == "good"]
    best = max((x for x in result["sub_scores"] if x["score"] is not None), key=lambda x: x["score"])
    summary_en = (f"Well done{', ' + name if name else ''}! Your talent score is {s}/100: {t['label']}. "
                  f"Your strongest area is {best['name'].lower()}.")
    summary_ur = (f"شاباش{' ' + name if name else ''}! آپ کا ٹیلنٹ اسکور {s}/100 ہے: {t['label_ur']}۔ "
                  f"آپ کی سب سے مضبوط چیز {best['name_ur']} ہے۔")
    tips_en, tips_ur = [], []
    for f in result["faults"][:3]:
        tips_en.append(f["text"])
        item = next(x for x in result["sub_scores"] if x["key"] == f["key"])
        tips_ur.append(f"{item['name_ur']} پر کام کریں۔ نیچے دی گئی مشقیں روزانہ کریں۔")
    if not tips_en:
        tips_en = ["Your action is solid. Keep recording every week to track consistency."]
        tips_ur = ["آپ کا ایکشن مضبوط ہے۔ ہر ہفتے ویڈیو بنا کر اپنی مستقل مزاجی دیکھیں۔"]
    if good:
        tips_en.append(f"Keep your {good[0]['name'].lower()}; it is already strong.")
        tips_ur.append(f"اپنی {good[0]['name_ur']} برقرار رکھیں، یہ پہلے ہی اچھی ہے۔")
    return {"summary_en": summary_en, "summary_ur": summary_ur,
            "tips_en": tips_en[:4], "tips_ur": tips_ur[:4], "source": "template"}


def coach(result: dict, name: str = "", age=None) -> dict:
    prompt = _prompt(name, age, result)
    for fn, src in ((_call_groq, "groq"), (_call_gemini, "gemini")):
        try:
            out = fn(prompt)
            if out and out.get("summary_en"):
                out["source"] = src
                return out
        except Exception:  # network, quota, bad JSON: fall through
            continue
    return _template(name, result)
