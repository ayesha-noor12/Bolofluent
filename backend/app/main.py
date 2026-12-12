from fastapi import Depends, FastAPI
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.db.session import get_db

app = FastAPI(
    title="Bolo Fluent API",
    description="Backend for the Bolo Fluent English learning app",
    version="0.1.0",
)


@app.get("/health")
def health(db: Session = Depends(get_db)):
    # Ask MySQL the simplest possible question. If it answers, the connection works.
    try:
        db.execute(text("SELECT 1"))
        database = "ok"
    except Exception:
        database = "unreachable"

    return {
        "status": "ok" if database == "ok" else "degraded",
        "database": database,
    }


@app.get("/hello/{name}")
def say_hello(name: str):
    return {"message": f"Hello {name}, welcome to Bolo Fluent!"}