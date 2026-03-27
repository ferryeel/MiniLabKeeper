# Mini-LabKeeper: PDF Generation Script
# Converts all markdown documentation to PDF format
# Requires: Pandoc (see install_pandoc.bat)

param(
    [switch]$Install = $false,
    [string]$Format = "pdf",
    [string]$OutputDir = "pdf_reports"
)

# Set working directory to script location
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptPath

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Mini-LabKeeper PDF Generation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if Pandoc is installed
$pandocCheck = pandoc --version 2>$null
if (-not $pandocCheck) {
    Write-Host "[ERROR] Pandoc is not installed!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Pandoc first:" -ForegroundColor Yellow
    Write-Host "  Option 1: choco install pandoc -y" -ForegroundColor Yellow
    Write-Host "  Option 2: winget install Pandoc.Pandoc" -ForegroundColor Yellow
    Write-Host "  Option 3: Download from https://pandoc.org/installing.html" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Or run: .\install_pandoc.bat" -ForegroundColor Yellow
    exit 1
}

Write-Host "[✓] Pandoc found:" -ForegroundColor Green
pandoc --version | Select-Object -First 1

# Create output directory
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Name $OutputDir | Out-Null
    Write-Host "[✓] Created output directory: $OutputDir" -ForegroundColor Green
}

Write-Host ""
Write-Host "Converting Markdown files to PDF..." -ForegroundColor Cyan
Write-Host ""

# Define documents to convert
$documents = @(
    @{ Source = "README.md"; Output = "$OutputDir/README.pdf"; Title = "Mini-LabKeeper: Project Overview" },
    @{ Source = "docs/ERROR_HANDLING.md"; Output = "$OutputDir/ERROR_HANDLING.pdf"; Title = "Part 6: Error Handling & Troubleshooting" },
    @{ Source = "docs/DEMO_GUIDE.md"; Output = "$OutputDir/DEMO_GUIDE.pdf"; Title = "End-to-End Demo Walkthrough" },
    @{ Source = "docs/USER_GUIDE.md"; Output = "$OutputDir/USER_GUIDE.pdf"; Title = "User Guide" },
    @{ Source = "docs/INTEGRATION_GUIDE.md"; Output = "$OutputDir/INTEGRATION_GUIDE.pdf"; Title = "Part 5: Attack Integration Guide" },
    @{ Source = "docs/API_DOCUMENTATION.md"; Output = "$OutputDir/API_DOCUMENTATION.pdf"; Title = "REST API Documentation" },
    @{ Source = "docs/TECHNICAL_REPORT.md"; Output = "$OutputDir/TECHNICAL_REPORT.pdf"; Title = "Technical Report" }
)

$successCount = 0
$failureCount = 0

foreach ($doc in $documents) {
    $source = $doc.Source
    $output = $doc.Output
    $title = $doc.Title
    
    # Check if source file exists
    if (-not (Test-Path $source)) {
        Write-Host "   ⚠ SKIPPED: $source (not found)" -ForegroundColor Yellow
        $failureCount++
        continue
    }
    
    try {
        Write-Host "   Converting: $source" -ForegroundColor White -NoNewline
        
        # Run pandoc with metadata
        & pandoc `
            --from markdown `
            --to pdf `
            --metadata title="$title" `
            --metadata author="Mini-LabKeeper" `
            --metadata date="$(Get-Date -Format 'yyyy-MM-dd')" `
            --toc `
            --number-sections `
            --standalone `
            "$source" `
            -o "$output" 2>$null
        
        if ($LASTEXITCODE -eq 0) {
            $fileSize = (Get-Item $output).Length / 1KB
            Write-Host " ✓ ($('{0:N0}' -f $fileSize) KB)" -ForegroundColor Green
            $successCount++
        } else {
            Write-Host " ✗ (ERROR)" -ForegroundColor Red
            $failureCount++
        }
    } catch {
        Write-Host " ✗ (EXCEPTION: $_)" -ForegroundColor Red
        $failureCount++
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "PDF Generation Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Successful: $successCount files" -ForegroundColor Green
Write-Host "  Failed: $failureCount files" -ForegroundColor $(if ($failureCount -eq 0) { "Green" } else { "Red" })
Write-Host "  Output Directory: $(Resolve-Path $OutputDir)" -ForegroundColor Cyan
Write-Host ""

# List generated files
if ($successCount -gt 0) {
    Write-Host "Generated Files:" -ForegroundColor Cyan
    Get-ChildItem $OutputDir -Filter "*.pdf" | ForEach-Object {
        $size = $_.Length / 1KB
        Write-Host "  ▪ $($_.Name) - $('{0:N0}' -f $size) KB" -ForegroundColor White
    }
    Write-Host ""
}

# Open output directory
if (Test-Path $OutputDir) {
    Write-Host "Opening output directory..." -ForegroundColor Cyan
    Invoke-Item $OutputDir
}

Write-Host ""
Write-Host "✓ PDF generation complete!" -ForegroundColor Green
