# Weakness Detection & Learning Plan (proposal module 6)

Developer: Ayesha Noor (FA23-BSE-087)

- **Performance data collection & AI weakness detection**: `analytics.py`
- **Personalized skill profile & learning plan generation**: `analytics.py` (skill profile), `plan_service.py` (plan)

| File | Purpose |
|---|---|
| `models.py` | Database tables `learning_plan` and `plan_task` |
| `analytics.py` | Reads writing/quiz/lesson data, detects weaknesses, builds the skill profile |
| `plan_service.py` | Builds the weekly plan and tracks task progress |
| `schemas.py` | API response shapes |
| `router.py` | API endpoints |

Endpoints: `GET /progress/weaknesses`, `GET /progress/skill-profile`, `GET /plans/current`,
`POST /plans/regenerate`, `POST /plans/tasks/{id}/complete`.

Tests: `backend/tests/weakness_detection_and_learning_plan/`.
Migration: `backend/alembic/versions/a7c3e91b2d40_learning_plan.py`.
