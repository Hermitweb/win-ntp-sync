
# Build EXE from PowerShell Scripts
# Requires: PowerShell (Run as Administrator)

Write-Host "=== Building EXE Files ===" -ForegroundColor Cyan
Write-Host ""

# Check admin
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")
if (-not $isAdmin) {
    Write-Host "ERROR: Please run this script as ADMINISTRATOR!" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Set execution policy
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

# Install PS2EXE if not installed
Write-Host "Checking for PS2EXE module..." -ForegroundColor Yellow
if (-not (Get-Module -ListAvailable -Name ps2exe)) {
    Write-Host "Installing ps2exe module..." -ForegroundColor Yellow
    Install-Module -Name ps2exe -Scope CurrentUser -Force -SkipPublisherCheck -Repository PSGallery
    Write-Host "ps2exe installed!" -ForegroundColor Green
}

# Import module
Write-Host "Importing ps2exe..." -ForegroundColor Yellow
Import-Module ps2exe -Force

# Go to project root (this script is in tools\)
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

Write-Host ""
Write-Host "Building EXE files..." -ForegroundColor Yellow
Write-Host ""

# Build 1: Console Version
Write-Host "1. Building TimeSync_Console.exe..." -ForegroundColor Cyan
Invoke-ps2exe -InputFile (Join-Path $root "scripts\TimeSync_Console.ps1") -OutputFile (Join-Path $root "TimeSync_Console.exe") -noConsole:$false -noError -x64
Write-Host "   TimeSync_Console.exe built!" -ForegroundColor Green

# Build 2: GUI Version
Write-Host ""
Write-Host "2. Building TimeSync.exe (GUI)..." -ForegroundColor Cyan
Invoke-ps2exe -InputFile (Join-Path $root "TimeSync.ps1") -OutputFile (Join-Path $root "TimeSync.exe") -noConsole:$true -noError -x64 -requireAdmin
Write-Host "   TimeSync.exe built!" -ForegroundColor Green

Write-Host ""
Write-Host "=== BUILD COMPLETED ===" -ForegroundColor Green
Write-Host "Check the project root for:"
Write-Host "  - TimeSync_Console.exe (Console version)"
Write-Host "  - TimeSync.exe (GUI version - requires admin)"
Write-Host ""
Read-Host "Press Enter to exit"
