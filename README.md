# ExMa

**Personal and Collaborative Expense Management System**

Software Engineering Course Project.

## Project Structure

- src/mobile_app: Flutter application (Android / iOS / Web)
- src/backend: Python FastAPI backend
- docs/reports: Project reports (Template 0, 1, 2, 3)
- docs/ai_logs: AI usage documentation
- docs/git_history: Git contribution reports

## Tech Stack

- Frontend: Flutter / Dart
- Backend: Python / FastAPI
- Database: PostgreSQL

## Development

Project initialization in progress.

## Markdown reports to PDF

Shared styling for all current and future report templates. Install once per clone:

```powershell
powershell -ExecutionPolicy Bypass -File tools/docs/setup.ps1
.\.venv-docs\Scripts\python.exe tools/docs/render.py tools/docs/examples/requirements.md
```

The render command calls Python directly and works when PowerShell blocks `.ps1`
scripts. It does not require activating the virtual environment.

See [rendering guide](docs/rendering.md) for batch export, per-document settings,
wide tables, and the shared theme. Output is written to `build/docs/`.
