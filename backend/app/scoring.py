"""Talent score: weighted, explainable 0-100 score plus faults and drills."""
from __future__ import annotations

import math

WEIGHTS = {"elbow": 0.20, "knee": 0.20, "separation": 0.15,
           "runup": 0.15, "balance": 0.15, "arm_speed": 0.15}

INFO = {
    "elbow": {
        "name": "Elbow action", "name_ur": "کہنی کا ایکشن",
        "what": "How much the bowling arm straightens during delivery. The ICC legal limit is 15°.",
    },
    "knee": {
        "name": "Front-knee brace", "name_ur": "اگلے گھٹنے کی مضبوطی",
        "what": "A straight, firm front knee at release turns run-up speed into ball speed.",
    },
    "separation": {
        "name": "Hip–shoulder separation", "name_ur": "کولہے اور کندھے کا فرق",
        "what": "The twist between hips and shoulders at landing. More twist stores more energy.",
    },
    "runup": {
        "name": "Run-up rhythm", "name_ur": "رن اپ کی روانی",
        "what": "A smooth, straight run-up that builds speed into the crease.",
    },
    "balance": {
        "name": "Balance at release", "name_ur": "ریلیز پر توازن",
        "what": "Head staying over the front foot when the ball is released.",
    },
    "arm_speed": {
        "name": "Arm speed", "name_ur": "بازو کی رفتار",
        "what": "How fast the bowling arm rotates. Relative to other players, not ball speed in km/h.",
    },
}

DRILLS = {
    "elbow": [
        {"title": "Wall bowling", "title_ur": "دیوار کے ساتھ بولنگ",
         "how": "Stand side-on 1 m from a wall and bowl without the ball, keeping the arm straight past the wall.",
         "reps": "3 sets × 10"},
        {"title": "Brace-and-release", "title_ur": "بریس اور ریلیز",
         "how": "From a standing position, bowl at half pace with a fully locked arm. Record and check.",
         "reps": "2 sets × 12"},
    ],
    "knee": [
        {"title": "Front-leg block", "title_ur": "اگلی ٹانگ کا بلاک",
         "how": "Walk two steps, plant the front leg straight and hold for 2 seconds before releasing.",
         "reps": "3 sets × 8"},
        {"title": "Single-leg squats", "title_ur": "ایک ٹانگ پر اسکواٹ",
         "how": "Slow squats on the front leg to build the strength to stay braced.",
         "reps": "3 sets × 10 each leg"},
    ],
    "separation": [
        {"title": "Medicine-ball throws", "title_ur": "میڈیسن بال تھرو",
         "how": "Side-on throws, leading with the hips and letting the shoulders follow. A water bottle works too.",
         "reps": "3 sets × 8"},
        {"title": "Hip-lead walk-throughs", "title_ur": "ہپ لیڈ واک تھرو",
         "how": "Walk through your action slowly, opening the hips first while keeping shoulders closed.",
         "reps": "2 sets × 10"},
    ],
    "runup": [
        {"title": "Marked run-up", "title_ur": "نشان والا رن اپ",
         "how": "Place stones or cones at every 4th step and hit them on each run-up.",
         "reps": "10 run-ups"},
        {"title": "Gradual acceleration", "title_ur": "آہستہ آہستہ رفتار",
         "how": "Start slow, build to your fastest speed in the last 5 steps. Never slow down at the crease.",
         "reps": "8 run-ups"},
    ],
    "balance": [
        {"title": "Eyes-on-target", "title_ur": "ہدف پر نظر",
         "how": "Place a cap on a good length. Keep your eyes on it from jump to follow-through.",
         "reps": "2 sets × 12 balls"},
        {"title": "Freeze at release", "title_ur": "ریلیز پر رکیں",
         "how": "Bowl at half pace and freeze at release. Your head should be above your front foot.",
         "reps": "2 sets × 10"},
    ],
    "arm_speed": [
        {"title": "Fast-arm shadow bowling", "title_ur": "تیز بازو شیڈو بولنگ",
         "how": "Bowl without a ball, focusing only on whipping the arm over as fast as possible.",
         "reps": "3 sets × 10"},
        {"title": "Resistance band pulls", "title_ur": "ریزسٹنس بینڈ",
         "how": "Overhead band pulls mimicking the bowling arm. A bicycle tube works as a band.",
         "reps": "3 sets × 15"},
    ],
}


def _fmt(v, unit):
    if v is None or (isinstance(v, float) and math.isnan(v)):
        return "—"
    if unit == "× height":
        return f"{v:.2f}× height"
    if unit == "%":
        return f"{v:.0f}%"
    return f"{v:.0f}{unit}"


def _status(score):
    return "good" if score >= 75 else ("ok" if score >= 50 else "work")


def _fault_text(key, metric) -> str | None:
    v = metric["value"]
    s = metric["score"]
    if s >= 75:
        return None
    if key == "elbow":
        return (f"Your elbow straightens by about {v:.0f}° during delivery, above the 15° legal limit."
                if v > 15 else f"Your elbow straightens by about {v:.0f}°, close to the 15° limit.")
    if key == "knee":
        return f"Your front knee bends to {v:.0f}° at release instead of staying braced near 170°."
    if key == "separation":
        lo, hi = 20, 45
        return ("Your hips and shoulders turn together, so you lose stored energy."
                if v < lo else "Your shoulders open too early compared with your hips.")
    if key == "runup":
        if metric.get("extra", {}).get("no_runup"):
            return "No run-up was detected. Include your full run-up in the video."
        return "Your run-up loses rhythm or slows down before the crease."
    if key == "balance":
        return "Your head falls away from your front foot at release."
    if key == "arm_speed":
        return "Your arm speed is below the level of strong fast bowlers."
    return None


def tier(score: float) -> dict:
    if score >= 85:
        return {"label": "Exceptional", "label_ur": "غیر معمولی", "color": "gold"}
    if score >= 70:
        return {"label": "High potential", "label_ur": "زبردست صلاحیت", "color": "green"}
    if score >= 55:
        return {"label": "Promising", "label_ur": "امید افزا", "color": "blue"}
    return {"label": "Developing", "label_ur": "سیکھ رہے ہیں", "color": "gray"}


def _missing(mt) -> bool:
    v = mt["value"]
    return v is None or (isinstance(v, float) and math.isnan(v)) or bool(np_isnan(v))


def np_isnan(v):
    try:
        return math.isnan(float(v))
    except (TypeError, ValueError):
        return True


def score(metrics: dict, detection_rate: float) -> dict:
    measured = [k for k in WEIGHTS if not _missing(metrics[k])]
    unmeasured = [k for k in WEIGHTS if k not in measured]
    wsum = sum(WEIGHTS[k] for k in measured) or 1.0
    total = sum(WEIGHTS[k] * metrics[k]["score"] for k in measured) / wsum
    items, faults = [], []
    for k in WEIGHTS:
        mt = metrics[k]
        if k in unmeasured:
            items.append({"key": k, **{f: INFO[k][f] for f in ("name", "name_ur", "what")},
                          "score": None, "status": "unmeasured", "value": None,
                          "display": "Not measured", "weight": WEIGHTS[k]})
            continue
        items.append({
            "key": k, **{f: INFO[k][f] for f in ("name", "name_ur", "what")},
            "score": round(mt["score"]), "status": _status(mt["score"]),
            "value": round(float(mt["value"]), 2),
            "display": _fmt(mt["value"], mt["unit"]), "weight": WEIGHTS[k],
        })
        text = _fault_text(k, mt)
        if text:
            faults.append({"key": k, "text": text, "severity": "high" if mt["score"] < 50 else "medium",
                           "joints": mt.get("joints", [])})
    faults.sort(key=lambda f: metrics[f["key"]]["score"])
    notes = [f"We couldn't measure {INFO[k]['name'].lower()}. Keep your whole body in the frame."
             for k in unmeasured]
    drills = []
    for f in faults[:3]:
        drills.extend(DRILLS[f["key"]])
    if not drills:
        drills = DRILLS["arm_speed"][:1] + DRILLS["balance"][:1]
    confidence = round(min(1.0, detection_rate) * len(measured) / len(WEIGHTS) * 100)
    return {"talent_score": round(total), "tier": tier(total), "sub_scores": items,
            "faults": faults, "drills": drills[:4], "confidence": confidence,
            "notes": notes}
