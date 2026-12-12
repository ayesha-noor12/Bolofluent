# Bolo Fluent

AI-powered English speaking and writing practice app (FYP, COMSATS Wah).
Team: Maimoona Muqddas, Ayesha Noor. Supervisor: Sir Hassan Sardar.

## Run the backend (Windows)
```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --reload
```
Open http://127.0.0.1:8000/docs