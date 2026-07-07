@echo off
REM ==========================================================================
REM RevIntel — one-command LOCAL server (Windows)
REM SQLite database, no MySQL/Redis/Nginx. App at http://localhost:8000
REM ==========================================================================
setlocal
cd /d "%~dp0"

echo ==^> [1/4] Python virtualenv + backend dependencies
cd backend
if not exist .venv ( python -m venv .venv )
call .venv\Scripts\activate.bat
pip install -q --upgrade pip
pip install -q -r requirements.txt

echo ==^> [2/4] Local .env (SQLite)
if not exist .env (
  for /f %%i in ('python -c "import secrets;print(secrets.token_urlsafe(48))"') do set SECRET=%%i
  (
    echo APP_NAME="RevIntel (Local)"
    echo ENVIRONMENT=local
    echo DEBUG=true
    echo SECRET_KEY=%SECRET%
    echo DATABASE_URL=sqlite+pysqlite:///./revintel_local.db
    echo FIRST_SUPERADMIN_EMAIL=admin@multiplier.express
    echo FIRST_SUPERADMIN_PASSWORD=Admin@12345
    echo ANTHROPIC_API_KEY=
  ) > .env
  echo     created backend\.env
)

echo ==^> [3/4] Database bootstrap (tables + seed)
python -m scripts.bootstrap_local

echo ==^> [4/4] Frontend build
cd ..\frontend
where npm >nul 2>nul
if %errorlevel%==0 (
  if not exist dist (
    call npm install --no-audit --no-fund
    call npm run build
  ) else (
    echo     dist\ exists — skipping rebuild
  )
) else (
  echo     npm not found — API-only mode, use /docs
)

cd ..\backend
echo.
echo ============================================================
echo   RevIntel local server:  http://localhost:8000
echo   API docs (Swagger):     http://localhost:8000/docs
echo   Login: admin@multiplier.express / Admin@12345
echo ============================================================
.venv\Scripts\uvicorn app.main:app --host 127.0.0.1 --port 8000
