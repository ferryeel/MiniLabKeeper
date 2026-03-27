# PDF & Video Export Guide for Mini-LabKeeper Part 6

This guide explains how to generate PDF reports and record demonstration videos for the Mini-LabKeeper project.

## Part 1: PDF Export Setup

### Prerequisites

- **Pandoc** (document converter)
- **PowerShell 5.0+** (Windows) or **Bash** (Linux/macOS)
- **7+ MB disk space** for generated PDFs

### Installation: Pandoc

#### Windows Option 1: Chocolatey (Recommended)
```powershell
# Run PowerShell as Administrator
choco install pandoc -y

# Verify
pandoc --version
```

#### Windows Option 2: Windows Package Manager
```powershell
# Run PowerShell as Administrator
winget install Pandoc.Pandoc

# Verify
pandoc --version
```

#### Windows Option 3: Manual Download
1. Visit: https://pandoc.org/installing.html
2. Download Windows installer (`.msi` file)
3. Run installer with default settings
4. Verify in PowerShell: `pandoc --version`

#### Linux (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install -y pandoc
pandoc --version
```

#### macOS
```bash
brew install pandoc
pandoc --version
```

---

## Generating PDFs

### Option 1: Automated Script (Recommended)

#### Windows (PowerShell)
```powershell
# Navigate to project directory
cd "D:\Semestre 2\stage\mini-labkeeper"

# Run PDF generation script
.\generate_pdfs.ps1

# PDFs generated to: pdf_reports/
```

**Output:**
```
PDF Generation Summary
  Successful: 7 files
  Failed: 0 files
  Output Directory: D:\...\mini-labkeeper\pdf_reports

Generated Files:
  ▪ README.pdf - 256 KB
  ▪ ERROR_HANDLING.pdf - 180 KB
  ▪ DEMO_GUIDE.pdf - 210 KB
  ▪ USER_GUIDE.pdf - 145 KB
  ▪ INTEGRATION_GUIDE.pdf - 220 KB
  ▪ API_DOCUMENTATION.pdf - 165 KB
  ▪ TECHNICAL_REPORT.pdf - 195 KB
```

#### Linux/macOS (Bash)
```bash
cd ~/mini-labkeeper
chmod +x generate_pdfs.sh
./generate_pdfs.sh

# PDFs generated to: pdf_reports/
```

### Option 2: Manual Generation

Convert individual markdown files:

```bash
# Basic conversion
pandoc docs/ERROR_HANDLING.md -o ERROR_HANDLING.pdf

# With table of contents and numbering
pandoc \
  --from markdown \
  --to pdf \
  --metadata title="Mini-LabKeeper: Error Handling" \
  --metadata author="Mini-LabKeeper" \
  --toc \
  --number-sections \
  --standalone \
  docs/ERROR_HANDLING.md \
  -o ERROR_HANDLING.pdf
```

### PDF Customization

Pandoc supports various options:

```bash
# Add custom stylesheet
pandoc -V geometry:margin=1in input.md -o output.pdf

# Change font
pandoc -V mainfont="Helvetica" input.md -o output.pdf

# Adjust page size
pandoc -V papersize:a4 input.md -o output.pdf

# Add custom header/footer
pandoc --include-in-header header.tex input.md -o output.pdf
```

---

## Part 2: Video Recording Setup

### OBS Studio Installation

#### Windows
1. Download from: https://obsproject.com/download
2. Run installer (choose default settings)
3. Launch OBS Studio

#### Linux (Ubuntu)
```bash
sudo apt update
sudo apt install -y obs-studio
obs-studio &
```

#### macOS
```bash
brew install --cask obs
```

### OBS Studio Configuration

#### Step 1: Create a New Scene

1. **File** → **New Profile** → Name: `Mini-LabKeeper-Demo`
2. **Scene** → **+** → Name: `Dashboard Demo`

#### Step 2: Add Browser Source

1. **Sources** → **+** → Select **Browser**
2. Configure:
   - Name: `Flask Dashboard`
   - URL: `http://127.0.0.1:5000`
   - Width: 1280
   - Height: 720
   - Enable: "Control audio with mute hotkey"

#### Step 3: Configure Audio

1. **Audio Mixer**:
   - Desktop Audio: Enable (captures Flask sounds)
   - Microphone: Enable (for narration)
2. **Mic Volume**: Set to ~-20dB (adjust for comfort)

#### Step 4: Configure Video Output

1. **Settings** → **Output** → **Recording**
   - Recording Path: `D:\Semestre 2\stage\mini-labkeeper\demo_video`
   - Recording Format: `mp4`
   - Video Bitrate: `6000` Kbps (YouTube HD quality)
   - Audio Bitrate: `192` Kbps
   - Encoder: `NVIDIA NVENC` (if GPU available) or `x264`

#### Step 5: Adjust Video Settings

1. **Settings** → **Video**
   - Canvas Resolution: `1920x1080` (1080p)
   - Downscale Filter: `Lanczos`
   - Common FPS Value: `30`

---

## Recording the Demo

### Pre-Recording Checklist

- [ ] Flask server running: `python app.py`
- [ ] Dashboard accessible: `http://127.0.0.1:5000`
- [ ] Kali SSH configured and tested
- [ ] Metasploit installed on Kali VM
- [ ] VMs created and configured
- [ ] Network connection stable
- [ ] Microphone tested (do a quick speak-test)
- [ ] Disk space available (~500 MB for 10-min video)

### Recording Steps

#### 1. Start OBS Studio
```bash
# Windows
"C:\Program Files\obs-studio\bin\64bit\obs64.exe"

# Or just search for "OBS Studio" in Start menu
```

#### 2. Verify Browser Source

- Check Flask dashboard loads in browser preview
- Adjust zoom/refresh rate if needed

#### 3. Test Recording (Optional)

1. Click **Start Recording**
2. Record 10 seconds
3. Click **Stop Recording**
4. Verify file created: `demo_video/` folder
5. Preview video (should look good)

#### 4. Start Main Recording Session

1. Click **Start Recording**
2. Take a breath...

#### 5. Demo Script

Follow [DEMO_GUIDE.md](/docs/DEMO_GUIDE.md) phases (adapt timing):

**[Total Duration: ~10 minutes]**

**Phase 1 (1 min)**: Setup & Verification
- "Hello, I'm demonstrating Mini-LabKeeper..."
- Show Flask dashboard loaded
- Point out 3 VM cards
- Show all VMs in STOPPED state

**Phase 2 (2 min)**: Start VMs
- "Starting Windows 10 target VM..."
- Click Windows10 Start button
- Wait for status change (~30 sec)
- "Starting Kali attacker VM..."
- Click Kali Start button
- Wait for status change (~30 sec)
- Verify both show RUNNING

**Phase 3 (3-4 min)**: Execute Attack
- Scroll to attack section
- Click "Execute Attack Now"
- Confirm dialog
- Watch loading spinner (1-2 min)
- Point out Flask terminal logs (show output growth)
- Explain what's happening behind the scenes

**Phase 4 (2 min)**: View Results
- Dashboard redirects to logs page
- Scroll through successful execution output
- Point out key indicators:
  - Metasploit Framework initialization
  - Vulnerability confirmation
  - Payload delivery
  - Meterpreter session established
- Download logs (optional)

**Phase 5 (1 min)**: Cleanup
- Return to dashboard
- Stop Windows10 VM (click Stop)
- Stop Kali VM (click Stop)
- Verify both STOPPED
- "Demo complete!"

#### 6. Stop Recording

1. Click **Stop Recording**
2. Audio/video automatically finalized
3. File saved to: `demo_video/`

---

## Post-Production Video Editing

### Basic Editing (if needed)

#### Option 1: OBS Studio Built-in Tools
- Clips: Trim sections during recording
- Scene Transitions: Smooth scene switches

#### Option 2: FFmpeg (Free, CLI)

```bash
# Trim video (remove first/last parts)
ffmpeg -i demo.mp4 -ss 00:00:05 -to 00:09:55 -c copy demo-trimmed.mp4

# Compress video (reduce file size)
ffmpeg -i demo.mp4 -vf scale=1280:-1 -b:v 3000k demo-compressed.mp4

# Add audio track
ffmpeg -i demo.mp4 -i narration.mp3 -c:v copy -c:a aac demo-with-audio.mp4
```

#### Option 3: GUI Video Editors
- **Free**: DaVinci Resolve, OpenShot, Shotcut
- **Paid**: Adobe Premiere Pro, Final Cut Pro

### Recommended Final Video

**Format**: MP4  
**Resolution**: 1920x1080 (1080p)  
**Frame Rate**: 30 FPS  
**Duration**: 8-10 minutes  
**File Size**: 200-400 MB  
**Bitrate**: 4-6 Mbps

---

## Uploading Video

### YouTube Upload

1. Sign in to https://www.youtube.com
2. Click **Create** → **Upload Video**
3. Select recorded video: `demo_video/demo-mini-labkeeper.mp4`
4. Fill in:
   - Title: `Mini-LabKeeper: MS17-010 Exploitation Demo`
   - Description: [See template below]
   - Tags: `cybersecurity, metasploit, MS17-010, virtualization`
5. Visibility: `Unlisted` (or `Public` for sharing)
6. Click Upload and wait for processing

### YouTube Description Template

```
Mini-LabKeeper: MS17-010 (EternalBlue) Cyber Security Lab Demo

This is a demonstration of an automated MS17-010 exploitation workflow 
leveraging a Flask web dashboard to control virtual machines and 
orchestrate Metasploit attacks.

Project Overview:
- VirtualBox hypervisor with Host-Only networking
- Windows 10 target VM (vulnerable to MS17-010)
- Kali Linux attacker VM (Metasploit Framework)
- Flask web dashboard for point-and-click exploitation
- Real-time log viewing and attack automation

Timeline:
00:00 - Dashboard overview
01:00 - Start target and attacker VMs
03:00 - Execute MS17-010 attack
06:00 - View attack logs and results
09:00 - Cleanup and conclusion

Project Components:
- Documentation: GitHub/GitLab repository
- Architecture: Virtualization + Web Framework
- Exploitation: Metasploit Framework
- Automation: Python subprocess integration
- Learning: Cybersecurity education lab

Technologies Used:
✓ VirtualBox 7.0+
✓ Flask 3.0.0
✓ Metasploit Framework 6.0+
✓ Kali Linux 2025.2
✓ Windows 10 (vulnerable to MS17-010)
✓ Bootstrap 5 UI
✓ Python 3.12

Educational Purpose: This project demonstrates vulnerability exploitation,  
network isolation, and automated attack workflows in a controlled educational 
environment. NOT for malicious use.

Repository: [Your GitHub/GitLab URL]
Documentation: [Links to PDF reports]

Keywords: #cybersecurity #metasploit #virtualization #flask #eternalblue 
#MS17010 #hackinglabs #networksecurity #penetrationtesting
```

### Other Platforms

#### Google Drive / OneDrive
```powershell
# Upload to cloud storage
Copy-Item demo_video\*.mp4 -Destination "Google Drive\Mini-LabKeeper"
```

#### GitHub Releases
1. Create git tag: `git tag -a v1.0`
2. Go to GitHub Releases
3. Add video file as binary attachment
4. Include release notes

---

## Troubleshooting Video Recording

### Problem: No Audio in Recording

**Solutions:**:
1. Check **Audio Mixer** settings in OBS
2. Verify microphone/desktop audio enabled
3. Test audio levels (should show green bars)
4. Restart OBS and try again

### Problem: Video Lags/Stutters

**Solutions**:
1. Reduce bitrate: 3000 Kbps instead of 6000
2. Use hardware encoder (NVIDIA NVENC)
3. Close other applications
4. Reduce browser source resolution (1280x720)

### Problem: Flask Dashboard Won't Load

**Solutions**:
1. Verify Flask running: `python app.py`
2. Test in browser: `http://127.0.0.1:5000`
3. In OBS, refresh browser source
4. Check OBS browser isolation settings

### Problem: Large File Size

**Solutions**:
1. Compress: `ffmpeg -i demo.mp4 -b:v 3000k output.mp4`
2. Use H.265 codec (better compression)
3. Trim unnecessary sections
4. Reduce resolution to 720p

---

## Final Deliverables Checklist

### PDF Export ✅
- [ ] Pandoc installed and verified
- [ ] PDF generation script tested
- [ ] All 7 PDFs generated successfully
- [ ] PDFs added to version control OR cloud storage
- [ ] PDF sizes reasonable (< 50 MB total)

### Video Recording ✅
- [ ] OBS Studio installed and configured
- [ ] Test recording completed
- [ ] Demo script practiced and timed
- [ ] Main recording completed (8-10 min)
- [ ] Video file verified playable
- [ ] Video uploaded to platform (YouTube/Drive)
- [ ] Video link shared in documentation

### Documentation ✅
- [ ] All markdown files reviewed and finalized
- [ ] README.md updated with Part 6
- [ ] ERROR_HANDLING.md created
- [ ] PDF links included in README
- [ ] Video link included in README
- [ ] DOCUMENTATION_REVIEW.md created

---

## Summary

**PDF Export Time**: 2-5 minutes (after Pandoc installation)  
**Video Recording Time**: 15-30 minutes (including setup + demo)  
**Total Effort**: ~45 minutes  
**Quality**: Professional presentation-ready

**Next Steps**:
1. ✅ Install Pandoc
2. ✅ Generate PDFs: `.\generate_pdfs.ps1`
3. ✅ Record demo: OBS Studio
4. ✅ Upload video: YouTube/Drive
5. ✅ Create git tag v1.0
6. ✅ Final submission

---

**Last Updated**: 2026-03-26  
**Version**: 1.0  
**Status**: Ready for final submission
