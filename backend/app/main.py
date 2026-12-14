"""Talaash AI API.

Endpoints
  GET  /health             liveness check
  POST /analyze            upload a video, get the full analysis back (demo / testing)
  POST /jobs               analyse a video already in Supabase storage (used by the app)
"""
from __future__ import annotations

import os
import tempfile
import threading
import traceback

from fastapi import BackgroundTasks, FastAPI, File, Form, Header, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from . import supa
from .analyze import analyze_video
from .pose import VideoError, get_model

app = FastAPI(title="Talaash AI API", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

MAX_MB = 80
_cpu = threading.Semaphore(1)   # one video at a time: the CPU is the bottleneck


@app.on_event("startup")
def warm_up():
    get_model()   # download weights and load once


@app.get("/health")
def health():
    return {"status": "ok", "supabase": supa.enabled()}


def _run(path: str, name: str, age, arm=None):
    with _cpu:
        return analyze_video(path, name, age, arm)


@app.post("/analyze")
async def analyze(video: UploadFile = File(...), name: str = Form(""), age: int | None = Form(None),
                  arm: str | None = Form(None)):
    data = await video.read()
    if len(data) > MAX_MB * 1024 * 1024:
        raise HTTPException(413, f"Video is larger than {MAX_MB} MB.")
    suffix = os.path.splitext(video.filename or "v.mp4")[1] or ".mp4"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as f:
        f.write(data)
        path = f.name
    try:
        return _run(path, name, age, arm)
    except VideoError as e:
        raise HTTPException(422, str(e))
    finally:
        os.unlink(path)


class Job(BaseModel):
    analysis_id: str


def _process(analysis_id: str):
    path = None
    try:
        row = supa.get_analysis(analysis_id)
        profile = supa.get_profile(row["player_id"]) or {}
        path = supa.download_video(row["video_path"])
        supa.update_analysis(analysis_id, {"status": "processing", "stage": "measuring"})
        result = _run(path, profile.get("full_name", "").split(" ")[0], profile.get("age"), profile.get("bowling_arm"))
        img_b64 = result.pop("release_image_b64")
        image_path = supa.upload_image(row["player_id"], analysis_id, img_b64)
        supa.update_analysis(analysis_id, {
            "status": "done", "stage": "done", "result": result,
            "talent_score": result["talent_score"], "image_path": image_path,
        })
        supa.refresh_best_score(row["player_id"])
    except VideoError as e:
        supa.update_analysis(analysis_id, {"status": "failed", "error": str(e)})
    except Exception:
        traceback.print_exc()
        supa.update_analysis(analysis_id, {"status": "failed",
                                           "error": "Something went wrong on our side. Please try again."})
    finally:
        if path and os.path.exists(path):
            os.unlink(path)


@app.post("/jobs", status_code=202)
def create_job(job: Job, tasks: BackgroundTasks, authorization: str = Header("")):
    if not supa.enabled():
        raise HTTPException(503, "Supabase is not configured on the server.")
    user = supa.verify_user(authorization)
    row = supa.get_analysis(job.analysis_id)
    if not row or row["player_id"] != user:
        raise HTTPException(404, "Analysis not found.")
    supa.update_analysis(job.analysis_id, {"status": "processing", "stage": "detecting"})
    tasks.add_task(_process, job.analysis_id)
    return {"accepted": True}
