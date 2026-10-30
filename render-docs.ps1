# All arguments are forwarded without interpreting document contents as commands.
& "$PSScriptRoot/.venv-docs/Scripts/python.exe" "$PSScriptRoot/tools/docs/render.py" @args
exit $LASTEXITCODE
