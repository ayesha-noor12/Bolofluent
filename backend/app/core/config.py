from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

ROOT_DIR = Path(__file__).resolve().parents[3]


class Settings(BaseSettings):
    # Reads BoloFluent/.env, then backend/.env (values in backend/.env win)
    model_config = SettingsConfigDict(
        env_file=(ROOT_DIR / ".env", ROOT_DIR / "backend" / ".env"), extra="ignore")

    # Database + login (Supabase)
    database_url: str
    supabase_url: str                     # e.g. https://abcd.supabase.co

    # ⚠️ Development only: skip token checks and act as DEV_USER_ID
    dev_auth_bypass: bool = False
    dev_user_id: str = ""

    # AI services
    languagetool_url: str = "http://localhost:8010"
    level_model_path: str = "ml/models/level_classifier.joblib"
    # Backup grammar checker used when LanguageTool is down (python -m ml.download_grammar_model)
    grammar_backup_enabled: bool = True
    grammar_backup_model_path: str = "ml/models/grammar_t5"

    # Writing practice rules (SRDS 4.3.4: tunable without changing code)
    writing_min_words: int = 30
    writing_max_words: int = 300          # NFR-1.3: feedback for up to 300 words
    score_error_weight: float = 5.0       # points lost per error, per 100 words
    score_warning_weight: float = 2.0     # points lost per warning, per 100 words
    default_writing_level: str = "A2"     # used until placement (UC-02) sets the real level

    # Learning path
    default_vocab_level: str = "A1"       # starting band until placement (UC-02) exists
    levels_per_band: int = 5              # numbered levels inside each CEFR band

    # Quizzes (SRDS 3.1.3 / 3.1.4 — all tunable without code changes, SRDS 4.3.4)
    quiz_question_count: int = 10
    checkpoint_question_count: int = 15
    quiz_duration_sec: int = 600          # 10 minutes
    checkpoint_duration_sec: int = 900    # 15 minutes
    checkpoint_pass_mark: int = 70
    heartbeat_interval_sec: int = 15      # app sends a heartbeat this often
    heartbeat_timeout_sec: int = 45       # SRDS 3.1.4: no heartbeat for 45 s → end attempt

    # Weakness detection + learning plan (SRDS 3.1.9, UC-08)
    weakness_window_days: int = 30        # only look at the last 30 days of activity
    weakness_half_life_days: float = 14   # a mistake 14 days old counts half as much
    weakness_min_score: float = 10       # below this (0–100) it is not called a weakness
    weakness_min_quiz_answers: int = 2    # need at least this many answers on a topic
    plan_length_days: int = 7             # UC-08 step 4: new plan when the old one is 7+ days old
    plan_top_weaknesses: int = 3          # how many weaknesses one plan targets
    plan_max_tasks: int = 6
    plan_foundation_score: int = 40       # average writing score below this → foundation plan
    plan_foundation_texts: int = 3        # short texts asked for in a foundation plan


settings = Settings()