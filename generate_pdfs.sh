#!/bin/bash

# Mini-LabKeeper: PDF Generation Script (Bash version)
# Converts all markdown documentation to PDF format
# Requires: Pandoc (sudo apt install pandoc / brew install pandoc)

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
OUTPUT_DIR="${SCRIPT_DIR}/pdf_reports"
FORMAT="pdf"

echo "========================================"
echo "Mini-LabKeeper PDF Generation"
echo "========================================"
echo ""

# Check if Pandoc is installed
if ! command -v pandoc &> /dev/null; then
    echo "[ERROR] Pandoc is not installed!" >&2
    echo ""
    echo "Please install Pandoc first:" >&2
    echo "  Ubuntu/Debian: sudo apt update && sudo apt install -y pandoc" >&2
    echo "  macOS: brew install pandoc" >&2
    echo "  Or download from: https://pandoc.org/installing.html" >&2
    exit 1
fi

echo "[✓] Pandoc found:"
pandoc --version | head -1

# Create output directory
mkdir -p "$OUTPUT_DIR"
echo "[✓] Output directory: $OUTPUT_DIR"
echo ""

echo "Converting Markdown files to PDF..."
echo ""

# Define documents to convert
declare -a DOCUMENTS=(
    "README.md:pdf_reports/README.pdf:Mini-LabKeeper: Project Overview"
    "docs/ERROR_HANDLING.md:pdf_reports/ERROR_HANDLING.pdf:Part 6: Error Handling & Troubleshooting"
    "docs/DEMO_GUIDE.md:pdf_reports/DEMO_GUIDE.pdf:End-to-End Demo Walkthrough"
    "docs/USER_GUIDE.md:pdf_reports/USER_GUIDE.pdf:User Guide"
    "docs/INTEGRATION_GUIDE.md:pdf_reports/INTEGRATION_GUIDE.pdf:Part 5: Attack Integration Guide"
    "docs/API_DOCUMENTATION.md:pdf_reports/API_DOCUMENTATION.pdf:REST API Documentation"
    "docs/TECHNICAL_REPORT.md:pdf_reports/TECHNICAL_REPORT.pdf:Technical Report"
)

SUCCESS_COUNT=0
FAILURE_COUNT=0

for doc in "${DOCUMENTS[@]}"; do
    IFS=':' read -r SOURCE OUTPUT TITLE <<< "$doc"
    
    # Check if source file exists
    if [ ! -f "$SOURCE" ]; then
        echo "   ⚠ SKIPPED: $SOURCE (not found)"
        ((FAILURE_COUNT++))
        continue
    fi
    
    echo -n "   Converting: $SOURCE ... "
    
    # Run pandoc with metadata
    if pandoc \
        --from markdown \
        --to pdf \
        --metadata title="$TITLE" \
        --metadata author="Mini-LabKeeper" \
        --metadata date="$(date +%Y-%m-%d)" \
        --toc \
        --number-sections \
        --standalone \
        "$SOURCE" \
        -o "$OUTPUT" 2>/dev/null; then
        
        FILE_SIZE=$(($(stat -f%z "$OUTPUT" 2>/dev/null || stat -c%s "$OUTPUT" 2>/dev/null) / 1024))
        echo "✓ (${FILE_SIZE} KB)"
        ((SUCCESS_COUNT++))
    else
        echo "✗ (ERROR)"
        ((FAILURE_COUNT++))
    fi
done

echo ""
echo "========================================"
echo "PDF Generation Summary"
echo "========================================"
echo "  Successful: $SUCCESS_COUNT files"
echo "  Failed: $FAILURE_COUNT files"
echo "  Output Directory: $OUTPUT_DIR"
echo ""

# List generated files
if [ "$SUCCESS_COUNT" -gt 0 ]; then
    echo "Generated Files:"
    ls -lh "$OUTPUT_DIR"/*.pdf 2>/dev/null | awk '{print "  ▪ " $9 " - " $5}'
    echo ""
fi

echo "✓ PDF generation complete!"
