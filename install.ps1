#Requires -Version 5.1
<#
.SYNOPSIS
    Install the skills in this repo into the current user's DSH profile.

.DESCRIPTION
    Links every directory under .\skills into %USERPROFILE%\.dsh\skills,
    copies .\bin\pdf2txt.py into %USERPROFILE%\.dsh\bin, and verifies PyMuPDF.
    Idempotent: a link is replaced, an existing real directory is moved aside
    to <name>.bak-<timestamp> (never deleted). Pulls the repo first when it is
    a git checkout.

.EXAMPLE
    .\install.ps1
    .\install.ps1 -NoPull
#>
[CmdletBinding()]
param(
    [switch]$NoPull,
    [switch]$SkipDependencyCheck
)

$ErrorActionPreference = 'Stop'

$Repo    = $PSScriptRoot
$DshHome = if ($env:DSH_HOME) { $env:DSH_HOME } else { Join-Path $env:USERPROFILE '.dsh' }
$SkillRoot = Join-Path $DshHome 'skills'
$BinRoot   = Join-Path $DshHome 'bin'
$Stamp     = Get-Date -Format 'yyyyMMdd-HHmmss'

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    $msg" -ForegroundColor Green }
function Write-Warn2($msg) { Write-Host "    $msg" -ForegroundColor Yellow }

# ---------------------------------------------------------------- pull
if (-not $NoPull -and (Test-Path (Join-Path $Repo '.git'))) {
    Write-Step 'Updating repo (git pull --ff-only)'
    try {
        Push-Location $Repo
        git pull --ff-only 2>&1 | ForEach-Object { if ($_ -and $_.ToString().Trim()) { Write-Host "    $_" } }
        if ($LASTEXITCODE -ne 0) {
            Write-Warn2 'git pull failed (offline or diverged); continuing with the local checkout'
        }
        Pop-Location
    } catch {
        Write-Warn2 "git pull skipped: $($_.Exception.Message)"
        if ((Get-Location).Path -eq $Repo) { Pop-Location }
    }
}

# ---------------------------------------------------------------- dirs
Write-Step "Preparing $DshHome"
foreach ($d in @($DshHome, $SkillRoot, $BinRoot)) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
}

# ---------------------------------------------------------------- skills
$skillSrc = Join-Path $Repo 'skills'
if (-not (Test-Path $skillSrc)) { throw "no skills/ directory in $Repo" }

# Drop links this installer created earlier whose repo directory no longer exists
# (a renamed or removed skill would otherwise stay on every machine as a dead link).
foreach ($entry in Get-ChildItem $SkillRoot -Force -ErrorAction SilentlyContinue) {
    if (-not ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
    $t = $entry.Target
    if ($t -is [array]) { $t = $t[0] }
    if ($t -and $t.StartsWith($skillSrc, [StringComparison]::OrdinalIgnoreCase) -and
        -not (Test-Path -LiteralPath $t)) {
        cmd /c rmdir "$($entry.FullName)" | Out-Null
        Write-Ok "removed stale link $($entry.Name)"
    }
}

foreach ($src in Get-ChildItem $skillSrc -Directory) {
    $name   = $src.Name
    $target = Join-Path $SkillRoot $name

    if (Test-Path -LiteralPath $target) {
        $item = Get-Item -LiteralPath $target -Force
        $isLink = $item.Attributes -band [IO.FileAttributes]::ReparsePoint
        if ($isLink) {
            # rmdir removes a junction/symlink only; it never touches the target's contents
            cmd /c rmdir "$target" | Out-Null
            Write-Ok "replaced existing link $name"
        } else {
            $backup = "$target.bak-$Stamp"
            Move-Item -LiteralPath $target -Destination $backup
            Write-Warn2 "moved existing directory aside -> $backup"
        }
    }

    cmd /c mklink /J "$target" "$($src.FullName)" | Out-Null
    if (-not (Test-Path -LiteralPath $target)) { throw "failed to link $target" }
    Write-Ok "linked $name -> $($src.FullName)"
}

# ---------------------------------------------------------------- tool
$toolSrc = Join-Path $Repo 'bin\pdf2txt.py'
if (Test-Path $toolSrc) {
    Copy-Item -LiteralPath $toolSrc -Destination (Join-Path $BinRoot 'pdf2txt.py') -Force
    Write-Ok "installed pdf2txt.py -> $(Join-Path $BinRoot 'pdf2txt.py')"
}

# ---------------------------------------------------------------- dependency
if (-not $SkipDependencyCheck) {
    Write-Step 'Checking PyMuPDF'
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $python) {
        Write-Warn2 'python not found on PATH; install Python 3.9+ and PyMuPDF before using the skill'
    } else {
        & $python.Source -c "import pymupdf" 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Warn2 'PyMuPDF missing; running: python -m pip install pymupdf'
            & $python.Source -m pip install --disable-pip-version-check pymupdf
        } else {
            Write-Ok "PyMuPDF present ($(& $python.Source -c 'import pymupdf; print(pymupdf.__version__)'))"
        }
    }
}

Write-Host ''
Write-Host "Done. Skills root: $SkillRoot" -ForegroundColor Green
Write-Host "Try:  & python `"$BinRoot\pdf2txt.py`" <paper>.pdf --drop-digit-lines" -ForegroundColor DarkGray
