---
title: Talaash AI
emoji: 🏏
colorFrom: green
colorTo: yellow
sdk: docker
app_port: 7860
---

# Talaash AI API

FastAPI service that scores a bowling video. See the main README for setup.

- `GET /health`
- `POST /analyze` (multipart `video`, optional `name`, `age`) returns the full analysis
- `POST /jobs` (`{"analysis_id": ...}` + user's Supabase token) analyses a video stored in Supabase
