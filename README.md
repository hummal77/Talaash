# Talaash: AI Cricket Talent Scout

A player records one bowling delivery on their phone. The AI finds their body in every frame, measures six parts of the bowling action, and gives a 0–100 talent score with coaching in English and Urdu. Academies search scored players on a dashboard and a map, then invite them to remote trials.

```
talaash/
├── backend/            Python AI API (FastAPI + YOLOv8n-pose)
│   ├── app/pose.py       finds the bowler, 17 body points per frame
│   ├── app/metrics.py    elbow, front knee, separation, run-up, balance, arm speed
│   ├── app/scoring.py    weighted talent score, faults, drills
│   ├── app/coach.py      English + Urdu coaching (Groq / Gemini, offline fallback)
│   ├── app/main.py       API: /health, /analyze, /jobs
│   └── tests/            synthetic-bowler tests (python -m pytest)
├── app/                Flutter app: player app (Android) + academy dashboard (web)
├── supabase/schema.sql database, security rules, storage
└── .github/workflows/  builds the APK and the web dashboard automatically
```

## 1. See it working first (5 minutes, nothing to set up)

The app has a **demo mode** with 16 sample players, trials and a talent map. It turns on automatically when no Supabase keys are set.

1. Create a GitHub repo, upload this folder, push to `main`.
2. Open the **Actions** tab and wait for "Build Talaash" (about 8–10 minutes).
3. Open the finished run, download **talaash-apk** and install it on your phone.

Long-press the logo on the welcome screen to open the admin demo.

## 2. Run the AI on your laptop

```bash
cd backend
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Test it with any bowling video:

```bash
curl -F video=@my_delivery.mp4 -F name=Ali http://localhost:8000/analyze
```

Or open http://localhost:8000/docs and use the upload button. The first run downloads the 6 MB pose model.

To use your laptop's AI from the phone during a demo, connect both to the same Wi-Fi and set the `API_URL` secret to `http://<laptop-ip>:8000`.

## 3. Go live (free)

| Step | Where | What to do |
|---|---|---|
| Database | supabase.com → New project | SQL Editor → paste `supabase/schema.sql` → Run. Authentication → Providers → Email: turn **off** "Confirm email" for the demo |
| AI server | huggingface.co → New Space → Docker | Upload the `backend` folder. Settings → Secrets: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, and optionally `GROQ_API_KEY` |
| App keys | GitHub repo → Settings → Secrets → Actions | `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `API_URL` (your Space URL, e.g. `https://name-talaash.hf.space`) |
| Web dashboard | GitHub repo → Settings → Pages | Source: **GitHub Actions**. The academy dashboard appears at `https://<user>.github.io/<repo>/` |
| Admin | Supabase SQL Editor | Run the last commented line of `schema.sql` with your email |

Push again and Actions builds the live APK and web dashboard.

> The `SUPABASE_SERVICE_ROLE_KEY` goes **only** on the AI server, never in GitHub secrets for the app.

## How the score works

| Metric | Measures | Weight |
|---|---|---|
| Elbow action | arm straightening during delivery (ICC limit 15°) | 20% |
| Front-knee brace | front knee angle at release | 20% |
| Hip–shoulder separation | twist between hips and shoulders at landing | 15% |
| Run-up rhythm | straight run-up that builds speed | 15% |
| Balance at release | head over the front foot | 15% |
| Arm speed | wrist rotation speed (relative, not km/h) | 15% |

Metrics the camera can't see are left out, not guessed, and the score is re-weighted. If fewer than 4 can be measured, the app asks for a better video. All thresholds are in `RULES` in `metrics.py`, ready for tuning against coach ratings.

## 3-day build plan

| Day | Goal | Done when |
|---|---|---|
| **1 · Today** | Code complete: AI backend, app, database, CI | ✅ Backend tests pass; the app is written; the workflow is ready |
| **2** | Get it running | Push to GitHub. Fix any build error (paste the red Actions log to Claude). Install the APK and click through demo mode. Run the backend on the laptop. Record 5 real bowling videos and test `/analyze` |
| **3** | Go live and rehearse | Set up Supabase, the HF Space and the GitHub secrets. Do the full flow end to end: sign up, upload, score, academy invite, trial, review. Record a 2-minute backup demo video |

## Viva demo script (3 minutes)

1. **Player app:** sign up as a player → record or choose a delivery → watch the stages → score, radar, release-frame skeleton → switch the coach to اردو → drills.
2. **Academy dashboard (web):** Discover → filter 70+ → talent map → open the player → invite to trial.
3. **Back on the phone:** accept the trial → upload → the academy reviews and sends feedback.

If the Wi-Fi fails, sign out and use **Explore the demo**. Everything still works with sample data.
