from pathlib import Path
from urllib.parse import quote_plus

from pydantic_settings import BaseSettings, SettingsConfigDict

# config.py lives in backend/app/core/  →  go up 3 folders to reach the project root,
# where the single shared .env file is.
ROOT_DIR = Path(__file__).resolve().parents[3]


class Settings(BaseSettings):
    # Tell pydantic-settings where .env is.
    # extra="ignore" → skip variables in .env that this class doesn't list
    # (e.g. MYSQL_ROOT_PASSWORD, which only Docker needs).
    model_config = SettingsConfigDict(env_file=ROOT_DIR / ".env", extra="ignore")

    # Each attribute is read from the .env variable with the same name
    # (case doesn't matter: mysql_user ← MYSQL_USER).
    mysql_database: str
    mysql_user: str
    mysql_password: str
    db_host: str = "127.0.0.1"   # default value if .env doesn't set it
    db_port: int = 3306

    @property
    def database_url(self) -> str:
        # quote_plus makes special characters in the password (like @ or #) safe inside a URL.
        password = quote_plus(self.mysql_password)
        return (
            f"mysql+pymysql://{self.mysql_user}:{password}"
            f"@{self.db_host}:{self.db_port}/{self.mysql_database}?charset=utf8mb4"
        )


# Create ONE settings object; the rest of the app imports this.
settings = Settings()