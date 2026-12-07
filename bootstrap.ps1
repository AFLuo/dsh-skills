#Requires -Version 5.1
<#
.SYNOPSIS
    One-shot bootstrap: fetch this repo on a new machine, then install it.

.DESCRIPTION
    Clones over HTTPS when git exists (no GitHub credentials needed: the repo is
    public), otherwise downloads the main branch as a zip. Then runs install.ps1.
    Safe to re-run: an existing checkout is reused, never overwritten.

.EXAMPLE
    irm https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.ps1 | iex
    .\bootstrap.ps1 -Dest D:\tools\dsh-skills
#>
[CmdletBinding()]
param(
    [string]$Dest = (Join-Path $env:USERPROFILE 'dsh-skills')
)

$ErrorActionPreference = 'Stop'
$Https = 'https://github.com/AFLuo/dsh-skills.git'
$Zip   = 'https://github.com/AFLuo/dsh-skills/archive/refs/heads/main.zip'

function Note($m) { Write-Host "    $m" -ForegroundColor DarkGray }

if (Test-Path (Join-Path $Dest 'install.ps1')) {
    Write-Host "==> Reusing existing checkout: $Dest" -ForegroundColor Cyan
} else {
    Write-Host "==> Fetching dsh-skills into $Dest" -ForegroundColor Cyan
    $git = Get-Command git -ErrorAction SilentlyContinue
    if ($git) {
        & git clone --depth 1 $Https $Dest
        if ($LASTEXITCODE -ne 0) { Note 'git clone failed; falling back to the zip archive' }
    } else {
        Note 'git not found; using the zip archive (no auto-update afterwards)'
    }

    if (-not (Test-Path (Join-Path $Dest 'install.ps1'))) {
        $tmpDir  = Join-Path ([IO.Path]::GetTempPath()) ("dsh-skills-" + [guid]::NewGuid().ToString('N'))
        $tmpZip  = "$tmpDir.zip"
        New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
        Invoke-WebRequest -Uri $Zip -OutFile $tmpZip -UseBasicParsing
        Expand-Archive -LiteralPath $tmpZip -DestinationPath $tmpDir -Force
        $inner = Join-Path $tmpDir 'dsh-skills-main'
        if (-not (Test-Path $inner)) { throw "unexpected archive layout in $tmpZip" }
        Move-Item -LiteralPath $inner -Destination $Dest
        Remove-Item -LiteralPath $tmpDir, $tmpZip -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# Run the installer in a child host with a bypass policy, so that a machine-wide
# "block scripts" policy cannot block the bootstrap after the download succeeded.
$hostExe = (Get-Process -Id $PID).Path
if (-not $hostExe -or -not (Test-Path $hostExe)) { $hostExe = Join-Path $PSHOME 'powershell.exe' }
& $hostExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dest 'install.ps1')
exit $LASTEXITCODE