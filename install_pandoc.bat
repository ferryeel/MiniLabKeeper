@echo off
REM Install Pandoc on Windows
REM This script installs Pandoc (required for PDF generation)

echo =================================================
echo Mini-LabKeeper: Pandoc Installation Script
echo =================================================
echo.
echo Pandoc is required to convert Markdown to PDF.
echo.

REM Check if Pandoc is already installed
where pandoc > nul 2>&1
if %errorlevel% equ 0 (
    echo [✓] Pandoc is already installed on this system
    pandoc --version
    exit /b 0
)

echo [!] Pandoc not found. Installing...
echo.
echo Choose installation method:
echo.
echo Option 1: Install via Chocolatey (if installed)
echo   choco install pandoc -y
echo.
echo Option 2: Install via Windows Package Manager
echo   winget install Pandoc.Pandoc
echo.
echo Option 3: Download installer manually
echo   Visit: https://pandoc.org/installing.html
echo   Download Windows installer and run
echo.
echo Option 4: Use Scoop (if installed)
echo   scoop install pandoc
echo.

echo ============================================
echo Installation Instructions
echo ============================================
echo.
echo USING CHOCOLATEY (Recommended):
echo   1. Open PowerShell as Administrator
echo   2. Run: choco install pandoc -y
echo   3. Close and reopen PowerShell
echo   4. Verify: pandoc --version
echo.
echo USING WINDOWS PACKAGE MANAGER (winget):
echo   1. Open PowerShell as Administrator
echo   2. Run: winget install Pandoc.Pandoc
echo   3. Close and reopen PowerShell
echo   4. Verify: pandoc --version
echo.
echo MANUAL DOWNLOAD:
echo   1. Visit: https://pandoc.org/installing.html
echo   2. Download the Windows installer (.msi file)
echo   3. Run the installer
echo   4. Verify: pandoc --version
echo.
echo ============================================
echo.
pause
