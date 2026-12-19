# Rebuild the generated index pages, commit everything, and push.
#
#   .\publish.ps1                         # auto commit message, push to GitHub
#   .\publish.ps1 "Add RecipeBook page"   # your own commit message
#   .\publish.ps1 "msg" -Phones           # also push to the phone servers
#   .\publish.ps1 -DryRun                 # rebuild + show what would be committed, no commit/push
param(
    [string]$Message = "",
    [switch]$Phones,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$env:PYTHONIOENCODING = "utf-8"   # lets the Python scripts print emoji on Windows
$PhoneRemotes = @("phone", "j8", "J8_25052026")

function Invoke-Step([string]$Label, [scriptblock]$Command) {
    Write-Host "`n== $Label" -ForegroundColor Cyan
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "$Label failed (exit code $LASTEXITCODE)" }
}

Invoke-Step "Building home page cards" { python build_home.py }
Invoke-Step "Building Archive index" { python Archive/01build_index.py }

Invoke-Step "Staging changes" { git add -A }
$staged = git diff --cached --name-status
if (-not $staged) {
    Write-Host "`nNothing changed - nothing to commit or push." -ForegroundColor Yellow
    exit 0
}
Write-Host "`nFiles in this commit:" -ForegroundColor Cyan
$staged | ForEach-Object { Write-Host "  $_" }

if ($DryRun) {
    git reset --quiet
    Write-Host "`nDry run: changes unstaged, nothing committed or pushed." -ForegroundColor Yellow
    exit 0
}

if (-not $Message) { $Message = "Update site " + (Get-Date -Format "yyyy-MM-dd HH:mm") }
Invoke-Step "Committing: $Message" { git commit --quiet -m $Message }
Invoke-Step "Pushing to GitHub (deploys GitHub Pages)" { git push origin main }

if ($Phones) {
    foreach ($remote in $PhoneRemotes) {
        Write-Host "`n== Pushing to $remote" -ForegroundColor Cyan
        git push $remote main
        if ($LASTEXITCODE -ne 0) { Write-Host "  $remote unreachable - skipped" -ForegroundColor Yellow }
    }
}

Write-Host "`nDone. Deploy status: https://github.com/AlexTkachenkov/TimeLineBuilder_Server/actions" -ForegroundColor Green
