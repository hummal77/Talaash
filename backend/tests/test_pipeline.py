"""Tests with a synthetic side-on bowler, where the true answers are known.

Run: python -m pytest -q   (from the backend folder)
"""
import math

import numpy as np

from app import metrics, scoring
from app.pose import KP, PoseTrack

FPS = 30.0


def make_bowler(elbow_bend=0.0, knee_collapse=0.0, head_offset=0.0, n=90):
    """Right-arm bowler running left to right, release at frame 70.

    elbow_bend:   degrees the arm straightens from horizontal to release
    knee_collapse: degrees the front knee bends between landing and release
    head_offset:  head ahead of/behind the front foot, as a fraction of height
    """
    H = 300.0
    xy = np.zeros((n, 17, 2), dtype=np.float32)
    release, ffc = 70, 64
    for t in range(n):
        speed = 4 + 6 * min(t, 60) / 60 if t < ffc else 1.0
        x = 50 + sum(4 + 6 * min(i, 60) / 60 for i in range(min(t, ffc))) + max(0, t - ffc) * 1.0
        hip = np.array([x, 300.0])
        sh = hip + [0, -100]
        nose = sh + [head_offset * H, -40]
        # rotate the bowling arm through the delivery (frames 58..76)
        phase = np.clip((t - 58) / (76 - 58), 0, 1)
        ang = math.radians(90 + 360 * phase)         # starts pointing down
        upper = np.array([math.cos(ang), math.sin(ang)]) * 45
        el = sh + upper
        # elbow angle: straightens by elbow_bend between arm-horizontal and release
        bend = 0.0
        if 58 <= t <= release:
            bend = elbow_bend * (1 - (t - 58) / (release - 58))
        fa = math.radians(math.degrees(ang) + bend)
        wr = el + np.array([math.cos(fa), math.sin(fa)]) * 45
        xy[t, KP["r_shoulder"]] = sh + [-3, 0]
        xy[t, KP["l_shoulder"]] = sh + [3, 0]
        xy[t, KP["r_elbow"]] = el
        xy[t, KP["r_wrist"]] = wr
        xy[t, KP["l_elbow"]] = sh + [10, 40]
        xy[t, KP["l_wrist"]] = sh + [15, 80]
        xy[t, KP["l_hip"]] = hip + [4, 0]
        xy[t, KP["r_hip"]] = hip + [-4, 0]
        xy[t, KP["nose"]] = nose
        # front (left) leg: planted from ffc, knee straight then maybe collapses
        foot = np.array([x + 40 if t < ffc else xy[ffc - 1, KP["l_ankle"], 0] if t > ffc else x + 40,
                         400.0 if t >= ffc else 380.0])
        knee_ang = 175 - (knee_collapse * min(1, max(0, (t - ffc) / (release - ffc))) if t >= ffc else 0)
        k = hip + (foot - hip) / 2
        off = 50 * math.cos(math.radians(knee_ang / 2)) * 0.9
        xy[t, KP["l_knee"]] = k + [off, 0]
        xy[t, KP["l_ankle"]] = foot
        xy[t, KP["r_knee"]] = hip + [-20, 50]
        xy[t, KP["r_ankle"]] = hip + [-30, 100]
    xy[:, KP["nose"], 0] = np.where(np.arange(n) == release,
                                     xy[release, KP["l_ankle"], 0] + head_offset * H, xy[:, KP["nose"], 0])
    return PoseTrack(fps=FPS, width=1280, height=720, xy=xy, conf=np.ones((n, 17)),
                     frames_total=n, frames_with_player=n)


def test_detects_right_arm_and_release():
    out = metrics.compute(make_bowler())
    assert out["events"]["bowling_arm"] == "right"
    assert 60 <= out["events"]["release_frame"] <= 76


def test_straight_arm_scores_full():
    m = metrics.compute(make_bowler(elbow_bend=0))["metrics"]
    assert m["elbow"]["value"] < 8
    assert m["elbow"]["score"] >= 95


def test_bent_arm_is_flagged():
    m = metrics.compute(make_bowler(elbow_bend=28))["metrics"]
    res = scoring.score(m, 1.0)
    assert m["elbow"]["value"] > 15
    assert any(f["key"] == "elbow" for f in res["faults"])


def test_head_falling_away_lowers_balance():
    good = metrics.compute(make_bowler(head_offset=0.0))["metrics"]["balance"]["score"]
    bad = metrics.compute(make_bowler(head_offset=0.4))["metrics"]["balance"]["score"]
    assert good > bad
    assert bad < 20


def test_score_shape():
    res = scoring.score(metrics.compute(make_bowler())["metrics"], 0.95)
    assert 0 <= res["talent_score"] <= 100
    assert len(res["sub_scores"]) == 6
    assert abs(sum(s["weight"] for s in res["sub_scores"]) - 1) < 1e-9
    assert res["drills"]
