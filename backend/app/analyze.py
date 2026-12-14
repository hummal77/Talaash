"""One function that runs the whole pipeline on a video file."""
from __future__ import annotations

import base64
import time

from . import coach, metrics, pose, scoring


def analyze_video(path: str, name: str = "", age=None, arm: str | None = None) -> dict:
    t0 = time.time()
    track, warnings = pose.extract(path)
    m = metrics.compute(track, arm)
    result = scoring.score(m["metrics"], track.detection_rate)
    if sum(1 for s in result["sub_scores"] if s["score"] is not None) < 4:
        raise pose.VideoError(
            "We couldn't see enough of your body to score this delivery. "
            "Record side-on from about 10 metres, with your head and feet in the frame."
        )
    if result["confidence"] < 70:
        warnings.append("Parts of your body were hidden in some frames, so this score is less certain.")
    result["coach"] = coach.coach(result, name, age)
    result["events"] = m["events"]
    result["warnings"] = warnings + result.pop("notes")

    frames = track.best_frames["_all"]
    r = m["events"]["release_frame"]
    joints = sorted({j for f in result["faults"][:2] for j in f["joints"]})
    jpg = pose.draw_overlay(frames[r], track.xy[r], joints)
    result["release_image_b64"] = base64.b64encode(jpg).decode()
    result["processing_seconds"] = round(time.time() - t0, 1)
    return result
