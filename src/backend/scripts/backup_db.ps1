param(
    [string]$BackupDir = ".\backups",
    [string]$RcloneRemote = ""
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

$ts = Get-Date -Format "yyyyMMdd_HHmmss"
$dumpFile = Join-Path $BackupDir "exma_$ts.dump"
$shaFile = "$dumpFile.sha256"

Write-Host "[BACKUP] Dumping PostgreSQL to $dumpFile ..."
docker compose exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc -f /tmp/exma_backup.dump'
if ($LASTEXITCODE -ne 0) {
    throw "pg_dump failed with exit code $LASTEXITCODE"
}
docker compose cp db:/tmp/exma_backup.dump $dumpFile
if ($LASTEXITCODE -ne 0) {
    throw "docker compose cp failed with exit code $LASTEXITCODE"
}
docker compose exec -T db rm -f /tmp/exma_backup.dump | Out-Null

$hash = (Get-FileHash -Path $dumpFile -Algorithm SHA256).Hash.ToLower()
"$hash  $(Split-Path -Leaf $dumpFile)" | Out-File -Encoding ascii -FilePath $shaFile
$recorded = ((Get-Content $shaFile -Raw).Trim() -split '\s+')[0].ToLower()
if ($recorded -ne $hash) {
    throw "SHA256 verification failed for $dumpFile"
}
Write-Host "[BACKUP] Created and verified $dumpFile (sha256: $hash)"

# Retain the latest 30 daily backups per NFR-12
$oldDumps = Get-ChildItem -Path $BackupDir -Filter "exma_*.dump" | Sort-Object LastWriteTime -Descending | Select-Object -Skip 30
foreach ($old in $oldDumps) {
    Remove-Item -Force $old.FullName -ErrorAction SilentlyContinue
    Remove-Item -Force "$($old.FullName).sha256" -ErrorAction SilentlyContinue
}

if ($RcloneRemote -ne "") {
    Write-Host "[BACKUP] Syncing off-site to $RcloneRemote ..."
    rclone copy $dumpFile $RcloneRemote
    rclone copy $shaFile $RcloneRemote
}
