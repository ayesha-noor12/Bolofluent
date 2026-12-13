from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

ROOT_DIR = Path(__file__).resolve().parents[3]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=ROOT_DIR / ".env", extra="ignore")

    # Database + login (Supabase)
    database_url: str
    supabase_url: str                     # e.g. https://abcd.supabase.co

    # ⚠️ Development only: skip token checks and act as DEV_USER_ID
    dev_auth_bypass: bool = False
    dev_user_id: str = ""

    # AI services
    languagetool_url: str = "http://localhost:8010"
    level_model_path: str = "ml/models/level_classifier.joblib"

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


settings = Settings()