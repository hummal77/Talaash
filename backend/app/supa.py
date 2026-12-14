"""Minimal Supabase REST client (service role). No extra SDK needed."""
from __future__ import annotations

import base64
import os
import tempfile

import httpx

URL = os.getenv("SUPABASE_URL", "").rstrip("/")
KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "")


def enabled() -> bool:
    return bool(URL and KEY)


def _h(extra=None):
    h = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}
    h.update(extra or {})
    return h


def verify_user(authorization: str) -> str:
    from fastapi import HTTPException
    token = authorization.removeprefix("Bearer ").strip()
    if not token:
        raise HTTPException(401, "Missing login token.")
    r = httpx.get(f"{URL}/auth/v1/user", headers={"apikey": KEY, "Authorization": f"Bearer {token}"}, timeout=15)
    if r.status_code != 200:
        raise HTTPException(401, "Login expired. Please sign in again.")
    return r.json()["id"]


def get_analysis(analysis_id: str) -> dict | None:
    r = httpx.get(f"{URL}/rest/v1/analyses", params={"id": f"eq.{analysis_id}", "select": "*"},
                  headers=_h(), timeout=15)
    r.raise_for_status()
    rows = r.json()
    return rows[0] if rows else None


def get_profile(user_id: str) -> dict | None:
    r = httpx.get(f"{URL}/rest/v1/profiles", params={"id": f"eq.{user_id}", "select": "*"},
                  headers=_h(), timeout=15)
    r.raise_for_status()
    rows = r.json()
    return rows[0] if rows else None


def update_analysis(analysis_id: str, data: dict):
    httpx.patch(f"{URL}/rest/v1/analyses", params={"id": f"eq.{analysis_id}"},
                headers=_h({"Content-Type": "application/json", "Prefer": "return=minimal"}),
                json=data, timeout=15).raise_for_status()


def download_video(path: str) -> str:
    r = httpx.get(f"{URL}/storage/v1/object/videos/{path}", headers=_h(), timeout=120)
    r.raise_for_status()
    suffix = os.path.splitext(path)[1] or ".mp4"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as f:
        f.write(r.content)
        return f.name


def upload_image(player_id: str, analysis_id: str, b64: str) -> str:
    path = f"{player_id}/{analysis_id}.jpg"
    httpx.post(f"{URL}/storage/v1/object/frames/{path}", content=base64.b64decode(b64),
               headers=_h({"Content-Type": "image/jpeg", "x-upsert": "true"}), timeout=60).raise_for_status()
    return path


def refresh_best_score(player_id: str):
    httpx.post(f"{URL}/rest/v1/rpc/refresh_best_score", json={"p_player": player_id},
               headers=_h({"Content-Type": "application/json"}), timeout=15).raise_for_status()
