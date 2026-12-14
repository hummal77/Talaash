"""Biomechanics: turn a pose track into bowling metrics.

All measurements are 2D, from a side-on phone video. They are estimates for
screening, not lab-grade values. Every threshold below lives in RULES so it
can be tuned against coach ratings without touching the logic.
"""
from __future__ import annotations

import numpy as np

from .pose import KP, PoseTrack

RULES = {
    "elbow_ok": 10.0,          # degrees of straightening that is clearly fine
    "elbow_legal": 15.0,       # ICC limit
    "elbow_zero": 30.0,        # score reaches 0
    "knee_good": 170.0,        # front knee angle at release, braced
    "knee_poor": 135.0,
    "sep_best": (20.0, 45.0),  # hip-shoulder separation sweet spot (degrees)
    "head_good": 0.10,         # head-to-front-foot distance / body height
    "head_poor": 0.35,
    "arm_slow": 500.0,         # wrist angular speed, deg/s
    "arm_fast": 1800.0,
}


def _angle(a, b, c) -> float:
    """Angle ABC in degrees (B is the joint)."""
    ba, bc = a - b, c - b
    n = np.linalg.norm(ba) * np.linalg.norm(bc)
    if n == 0 or np.isnan(n):
        return float("nan")
    return float(np.degrees(np.arccos(np.clip(np.dot(ba, bc) / n, -1, 1))))


def _lin(v, lo, hi):
    """0 at lo, 100 at hi, clamped; works in both directions."""
    if np.isnan(v):
        return 50.0
    return float(np.clip((v - lo) / (hi - lo), 0, 1) * 100)


def _p(track: PoseTrack, t: int, name: str):
    return track.xy[t, KP[name]]


def body_height(track: PoseTrack) -> float:
    nose = track.xy[:, KP["nose"], 1]
    ank = np.nanmean(track.xy[:, [KP["l_ankle"], KP["r_ankle"]], 1], axis=1)
    h = np.nanmedian(ank - nose)
    return float(h) if h and h > 20 else track.height * 0.6


def detect_bowling_arm(track: PoseTrack, hint: str | None = None) -> tuple[str, np.ndarray]:
    """Bowling arm = the arm that whips over the top fastest while ABOVE the shoulder.

    The player's profile already says which arm they bowl with; when given
    (hint = 'left' / 'right') we trust it, because the front arm also swings
    fast during the gather and can fool the detector.
    """
    bh = body_height(track)
    speeds, scores = {}, {}
    for side in ("l", "r"):
        sh = track.xy[:, KP[f"{side}_shoulder"]]
        wr = track.xy[:, KP[f"{side}_wrist"]]
        ang = np.unwrap(np.nan_to_num(np.arctan2(wr[:, 1] - sh[:, 1], wr[:, 0] - sh[:, 0])))
        speed = np.nan_to_num(np.abs(np.gradient(np.degrees(ang))) * track.fps)
        above = np.nan_to_num((sh[:, 1] - wr[:, 1]) / bh) > 0.15   # wrist well above shoulder
        speeds[side] = speed
        scores[side] = float(np.max(speed * above)) if above.any() else 0.0
    if hint in ("left", "right"):
        side = hint[0]
    else:
        side = max(scores, key=scores.get)
    return side, speeds[side]


def find_events(track: PoseTrack, side: str, speed: np.ndarray) -> dict:
    fps = track.fps
    T = track.xy.shape[0]
    bh = body_height(track)
    sh_y = track.xy[:, KP[f"{side}_shoulder"], 1]
    wr_y = track.xy[:, KP[f"{side}_wrist"], 1]
    above = np.nan_to_num((sh_y - wr_y) / bh) > 0.15
    fast = np.where(above, speed, 0)
    peak = int(np.argmax(fast)) if fast.max() > 0 else int(np.argmax(speed))
    w = max(2, int(0.2 * fps))
    lo, hi = max(0, peak - w), min(T, peak + w + 1)
    seg = wr_y[lo:hi]
    release = lo + int(np.nanargmin(seg)) if not np.all(np.isnan(seg)) else peak

    front = "l" if side == "r" else "r"
    w2 = max(3, int(0.4 * fps))
    a, b = max(0, release - w2), release + 1
    ank_y = track.xy[a:b, KP[f"{front}_ankle"], 1]
    if np.all(np.isnan(ank_y)):
        ffc = a
    else:
        thresh = np.nanmax(ank_y) - 0.02 * body_height(track)
        hits = np.where(ank_y >= thresh)[0]
        ffc = a + int(hits[0]) if len(hits) else a

    # ICC window: from the moment the upper arm reaches horizontal (elbow at
    # shoulder height) until release. Walk back from release while the elbow
    # stays at or above shoulder level; the most-bent elbow in that window is
    # the reference angle.
    best, arm_h = 999.0, release
    t = release
    limit = max(0, release - int(0.4 * fps))
    while t >= limit:
        sh_p, el_p, wr_p = (track.xy[t, KP[f"{side}_{j}"]] for j in ("shoulder", "elbow", "wrist"))
        if np.isnan(sh_p).any() or np.isnan(el_p).any() or np.isnan(wr_p).any():
            t -= 1
            continue
        if el_p[1] > sh_p[1] + 0.05 * bh:   # elbow below the shoulder: window starts after this
            break
        ang = _angle(sh_p, el_p, wr_p)
        if ang < best:
            best, arm_h = ang, t
        t -= 1
    return {"release": release, "ffc": ffc, "arm_horizontal": min(arm_h, release), "front": front}


def compute(track: PoseTrack, arm_hint: str | None = None) -> dict:
    side, speed = detect_bowling_arm(track, arm_hint)
    ev = find_events(track, side, speed)
    r, ffc, ah, front = ev["release"], ev["ffc"], ev["arm_horizontal"], ev["front"]
    bh = body_height(track)
    fps = track.fps
    m = {}

    # 1. Elbow extension
    e_h = _angle(_p(track, ah, f"{side}_shoulder"), _p(track, ah, f"{side}_elbow"), _p(track, ah, f"{side}_wrist"))
    e_r = _angle(_p(track, r, f"{side}_shoulder"), _p(track, r, f"{side}_elbow"), _p(track, r, f"{side}_wrist"))
    ext = max(0.0, e_r - e_h) if not (np.isnan(e_r) or np.isnan(e_h)) else float("nan")
    if not np.isnan(ext) and ext > 35:
        ext = float("nan")   # beyond what 2D video can measure reliably: report as not measured
    if np.isnan(ext):
        s = 50.0
    elif ext <= RULES["elbow_ok"]:
        s = 100.0
    elif ext <= RULES["elbow_legal"]:
        s = 100 - (ext - RULES["elbow_ok"]) / (RULES["elbow_legal"] - RULES["elbow_ok"]) * 30
    else:
        s = 70 * (1 - min(1, (ext - RULES["elbow_legal"]) / (RULES["elbow_zero"] - RULES["elbow_legal"])))
    m["elbow"] = dict(value=ext, unit="°", score=s, joints=[KP[f"{side}_elbow"]])

    # 2. Front-knee brace
    k_f = _angle(_p(track, ffc, f"{front}_hip"), _p(track, ffc, f"{front}_knee"), _p(track, ffc, f"{front}_ankle"))
    k_r = _angle(_p(track, r, f"{front}_hip"), _p(track, r, f"{front}_knee"), _p(track, r, f"{front}_ankle"))
    brace = k_r - k_f
    s = _lin(k_r, RULES["knee_poor"], RULES["knee_good"])
    if not np.isnan(brace):
        s = float(np.clip(s + min(brace, 10) - 1.5 * max(-brace, 0), 0, 100))
    m["knee"] = dict(value=k_r, unit="°", score=s, extra={"at_contact": k_f, "change": brace},
                     joints=[KP[f"{front}_knee"]])

    # 3. Hip-shoulder separation (estimated from projected widths)
    def rot(a, b):
        wdt = np.linalg.norm(track.xy[:, KP[a]] - track.xy[:, KP[b]], axis=1)
        ref = np.nanpercentile(wdt, 95) if not np.all(np.isnan(wdt)) else np.nan
        return np.degrees(np.arccos(np.clip(wdt / ref, 0, 1)))
    sep = float(abs(rot("l_shoulder", "r_shoulder")[ffc] - rot("l_hip", "r_hip")[ffc]))
    lo_s, hi_s = RULES["sep_best"]
    if np.isnan(sep):
        s = 50.0
    elif lo_s <= sep <= hi_s:
        s = 100.0
    elif sep < lo_s:
        s = 40 + 60 * sep / lo_s
    else:
        s = max(40.0, 100 - (sep - hi_s) * 2)
    m["separation"] = dict(value=sep, unit="°", score=s, joints=[KP["l_hip"], KP["r_hip"]])

    # 4. Run-up rhythm and alignment
    hip_x = np.nanmean(track.xy[: ffc + 1, [KP["l_hip"], KP["r_hip"]], 0], axis=1)
    vx = np.gradient(hip_x) * fps / bh if len(hip_x) > 3 else np.array([0.0])
    moving = np.abs(vx) > 0.3
    if moving.sum() >= max(3, fps * 0.4):
        direction = np.sign(np.nanmedian(vx[moving]))
        consistency = float(np.mean(np.sign(vx[moving]) == direction))
        spd = np.abs(vx[moving])
        third = max(1, len(spd) // 3)
        build = float(np.mean(spd[-third:]) / (np.mean(spd[:third]) + 1e-6))
        s = 70 * consistency + 30 * min(1.0, build)
        runup = dict(value=consistency * 100, unit="%", score=float(s), extra={"speed_build": build})
    else:
        runup = dict(value=float("nan"), unit="%", score=50.0, extra={"no_runup": True})
    runup["joints"] = [KP["l_hip"], KP["r_hip"]]
    m["runup"] = runup

    # 5. Balance at release: head over the front foot
    head_x = _p(track, r, "nose")[0]
    foot_x = _p(track, r, f"{front}_ankle")[0]
    d = abs(head_x - foot_x) / bh if not (np.isnan(head_x) or np.isnan(foot_x)) else float("nan")
    m["balance"] = dict(value=d, unit="× height", score=_lin(d, RULES["head_poor"], RULES["head_good"]),
                        joints=[KP["nose"]])

    # 6. Arm speed (relative)
    lo_w, hi_w = max(0, r - int(0.3 * fps)), min(len(speed), r + int(0.1 * fps) + 1)
    peak = float(np.max(speed[lo_w:hi_w])) if hi_w > lo_w else float(np.max(speed))
    m["arm_speed"] = dict(value=peak, unit="°/s", score=_lin(peak, RULES["arm_slow"], RULES["arm_fast"]),
                          joints=[KP[f"{side}_wrist"]])

    events = {"release_frame": r, "front_foot_contact_frame": ffc, "fps": fps,
              "release_time": round(r / fps, 2), "bowling_arm": "right" if side == "r" else "left"}
    return {"metrics": m, "events": events}
