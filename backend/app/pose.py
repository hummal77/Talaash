"""Pose extraction: YOLOv8n-pose (pretrained on COCO, 17 keypoints).

Finds the bowler in every frame and returns a clean keypoint track.
Runs on CPU. Weights (6 MB) download automatically on first use.
"""
from __future__ import annotations

from dataclasses import dataclass, field

import cv2
import numpy as np

# COCO keypoint indices
KP = {
    "nose": 0,
    "l_shoulder": 5, "r_shoulder": 6,
    "l_elbow": 7, "r_elbow": 8,
    "l_wrist": 9, "r_wrist": 10,
    "l_hip": 11, "r_hip": 12,
    "l_knee": 13, "r_knee": 14,
    "l_ankle": 15, "r_ankle": 16,
}

SKELETON = [
    (5, 7), (7, 9), (6, 8), (8, 10), (5, 6), (5, 11), (6, 12), (11, 12),
    (11, 13), (13, 15), (12, 14), (14, 16), (0, 5), (0, 6),
]

MAX_FPS = 30          # analyse at most 30 frames per second
MAX_SECONDS = 30      # analyse at most the first 30 seconds
MAX_SIDE = 640        # resize long side for speed
MIN_CONF = 0.35       # keypoint confidence threshold

_model = None


def get_model():
    global _model
    if _model is None:
        from ultralytics import YOLO
        _model = YOLO("yolov8n-pose.pt")
    return _model


@dataclass
class PoseTrack:
    fps: float
    width: int
    height: int
    xy: np.ndarray            # (T, 17, 2) pixel coords, NaN where missing
    conf: np.ndarray          # (T, 17)
    frames_total: int
    frames_with_player: int
    best_frames: dict = field(default_factory=dict)  # idx -> BGR image (kept for overlay)

    @property
    def detection_rate(self) -> float:
        return self.frames_with_player / max(self.frames_total, 1)


class VideoError(ValueError):
    """Raised for videos we cannot analyse. Message is shown to the player."""


def read_video(path: str):
    cap = cv2.VideoCapture(path)
    if not cap.isOpened():
        raise VideoError("We could not open this video. Please record it again.")
    src_fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    if src_fps <= 1 or src_fps > 240:
        src_fps = 30.0
    step = max(1, round(src_fps / MAX_FPS))
    fps = src_fps / step
    frames, i = [], 0
    while True:
        ok, frame = cap.read()
        if not ok:
            break
        if i % step == 0:
            h, w = frame.shape[:2]
            scale = MAX_SIDE / max(h, w)
            if scale < 1:
                frame = cv2.resize(frame, (int(w * scale), int(h * scale)), interpolation=cv2.INTER_AREA)
            frames.append(frame)
            if len(frames) >= MAX_SECONDS * fps:
                break
        i += 1
    cap.release()
    if len(frames) < fps * 1.5:
        raise VideoError("The video is too short. Record at least 3 seconds including your run-up.")
    return frames, fps


def check_quality(frames) -> list[str]:
    """Cheap checks before running the model. Returns warnings (not fatal)."""
    warnings = []
    sample = frames[:: max(1, len(frames) // 12)]
    brightness = np.mean([cv2.cvtColor(f, cv2.COLOR_BGR2GRAY).mean() for f in sample])
    if brightness < 45:
        warnings.append("The video is quite dark. Record in daylight for a more accurate score.")
    sharp = np.median([cv2.Laplacian(cv2.cvtColor(f, cv2.COLOR_BGR2GRAY), cv2.CV_64F).var() for f in sample])
    if sharp < 15:
        warnings.append("The video looks blurry. Keep the phone still, or rest it on something.")
    return warnings


def extract(path: str) -> tuple[PoseTrack, list[str]]:
    frames, fps = read_video(path)
    warnings = check_quality(frames)
    model = get_model()
    T = len(frames)
    xy = np.full((T, 17, 2), np.nan, dtype=np.float32)
    conf = np.zeros((T, 17), dtype=np.float32)
    prev_center = None
    found = 0
    for t in range(0, T, 8):
        batch = frames[t:t + 8]
        results = model(batch, verbose=False, imgsz=MAX_SIDE)
        for j, r in enumerate(results):
            if r.boxes is None or len(r.boxes) == 0 or r.keypoints is None:
                continue
            boxes = r.boxes.xyxy.cpu().numpy()
            centers = (boxes[:, :2] + boxes[:, 2:]) / 2
            areas = (boxes[:, 2] - boxes[:, 0]) * (boxes[:, 3] - boxes[:, 1])
            if prev_center is None:
                k = int(np.argmax(areas))           # start with the biggest person
            else:                                   # then follow the same person
                d = np.linalg.norm(centers - prev_center, axis=1)
                k = int(np.argmin(d - 0.0005 * areas))
            prev_center = centers[k]
            kxy = r.keypoints.xy[k].cpu().numpy()
            kc = r.keypoints.conf[k].cpu().numpy() if r.keypoints.conf is not None else np.ones(17)
            kxy[kc < MIN_CONF] = np.nan
            xy[t + j] = kxy
            conf[t + j] = kc
            found += 1
    h, w = frames[0].shape[:2]
    if found < T * 0.4:
        raise VideoError(
            "We could not see the bowler clearly. Record side-on, with your whole body in the frame."
        )
    track = PoseTrack(fps=fps, width=w, height=h, xy=smooth(xy), conf=conf,
                      frames_total=T, frames_with_player=found)
    track.best_frames = {"_all": frames}
    return track, warnings


def smooth(xy: np.ndarray, win: int = 3) -> np.ndarray:
    """Fill short gaps by interpolation, then apply a small moving average."""
    out = xy.copy()
    T = xy.shape[0]
    idx = np.arange(T)
    for k in range(xy.shape[1]):
        for c in range(2):
            s = out[:, k, c]
            ok = ~np.isnan(s)
            if ok.sum() >= 2:
                s[~ok] = np.interp(idx[~ok], idx[ok], s[ok])
                kernel = np.ones(win) / win
                pad = np.pad(s, (win // 2, win // 2), mode="edge")
                out[:, k, c] = np.convolve(pad, kernel, mode="valid")
    return out


def draw_overlay(frame: np.ndarray, kxy: np.ndarray, highlight: list[int] | None = None) -> bytes:
    """Skeleton over the release frame, returned as JPEG bytes."""
    img = frame.copy()
    overlay = img.copy()
    accent = (60, 200, 120)   # green
    warn = (40, 140, 255)     # orange
    hl = set(highlight or [])
    for a, b in SKELETON:
        pa, pb = kxy[a], kxy[b]
        if np.isnan(pa).any() or np.isnan(pb).any():
            continue
        color = warn if (a in hl or b in hl) else accent
        cv2.line(overlay, tuple(int(v) for v in pa), tuple(int(v) for v in pb), color, 4, cv2.LINE_AA)
    for k in range(17):
        p = kxy[k]
        if np.isnan(p).any():
            continue
        cv2.circle(overlay, tuple(int(v) for v in p), 5, (255, 255, 255), -1, cv2.LINE_AA)
    img = cv2.addWeighted(overlay, 0.85, img, 0.15, 0)
    ok, buf = cv2.imencode(".jpg", img, [cv2.IMWRITE_JPEG_QUALITY, 85])
    return buf.tobytes() if ok else b""
