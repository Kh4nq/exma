$ErrorActionPreference = 'Stop'
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
Push-Location $repo
try {
    python -m venv .venv-docs
    if ($LASTEXITCODE -ne 0) { throw 'Cannot create Python virtual environment.' }
    & .venv-docs/Scripts/python.exe -m pip install -r tools/docs/requirements.txt
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
    $env:PLAYWRIGHT_BROWSERS_PATH = Join-Path $repo '.cache/docs-browser'
    & .venv-docs/Scripts/python.exe -m playwright install chromium
    if ($LASTEXITCODE -ne 0) { throw 'Chromium installation failed.' }
    Write-Host 'Ready. Run: .\.venv-docs\Scripts\python.exe tools/docs/render.py path/to/report.md'
} finally { Pop-Location }
