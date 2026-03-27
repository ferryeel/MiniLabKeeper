# Mini-LabKeeper: Flask Dashboard & Virtual Lab

A cybersecurity education project demonstrating automated exploitation of the **MS17-010 (EternalBlue)** vulnerability using a Flask web dashboard that controls virtual machines in VirtualBox.

## 📋 Project Vision

Build a web-based dashboard that:
- Manages three isolated virtual machines (Windows 10, Kali Linux, Android-x86)
- Provides point-and-click controls to start/stop VMs
- Automates the execution of the MS17-010/EternalBlue attack scenario
- Logs attack attempts and displays results in real-time

## 🎯 Target Skills

- **Virtualization**: VirtualBox configuration & VM networking
- **Networking**: Host-Only networks, static IP assignment, network isolation
- **Python**: Backend development with subprocess automation
- **Web Development**: Flask REST API + Bootstrap 5 responsive UI
- **Cybersecurity**: Metasploit 6, exploit automation, payload generation
- **DevOps**: Shell scripting, snapshot management, reproducible environments

## 🏗️ Architecture

```
┌─────────────────── PC Hôte ──────────────────┐
│  Flask Dashboard (127.0.0.1:5000)            │
│  ├── GET /              (Dashboard)          │
│  ├── POST /vm/*/start   (VM Control)         │
│  ├── POST /vm/*/stop    (VM Control)         │
│  ├── POST /lab/attack   (Exploit Trigger)    │
│  └── GET /log           (Log Viewer)         │
│                                               │
│  ↓ (VBoxManage subprocess calls)             │
│                                               │
│  ┌─────────────────────────────────────┐     │
│  │ VirtualBox Network: 192.168.56.0/24 │     │
│  │ ├── Host:      192.168.56.1         │     │
│  │ ├── Windows10: 192.168.56.10        │     │
│  │ ├── Kali:      192.168.56.20        │     │
│  │ └── Android:   192.168.56.30        │     │
│  └─────────────────────────────────────┘     │
└──────────────────────────────────────────────┘
```

## 📦 Tech Stack

| Layer | Component | Version | Role |
|-------|-----------|---------|------|
| **Hypervisor** | VirtualBox | 7.0+ | VM creation/management |
| **Network** | Host-Only + NAT | N/A | Isolation + Internet |
| **Exploitation** | Metasploit | 6.0+ | Exploit delivery |
| **Backend** | Flask + Python | 3.0 / 3.12 | API + orchestration |
| **Frontend** | Bootstrap 5 | 5.3+ | Responsive UI |
| **Storage** | JSON | N/A | State & logs |

## 🚀 Quick Start (Week 1-2)

### Prerequisites

1. **VirtualBox 7** with Extension Pack installed
2. **Python 3.12** (or 3.10+)
3. **Windows 10**, **Kali 2025.2**, and **Android-x86** ISOs downloaded
4. **Git** for version control

### Installation Steps

```bash
# 1. Clone repository
git clone <repo-url> mini-labkeeper
cd mini-labkeeper

# 2. Create Python virtual environment
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# 3. Install Python dependencies
pip install -r requirements.txt

# 4. Configure VirtualBox Host-Only network (see docs/PRACTICAL_TUTORIALS.md #5.1)
VBoxManage hostonlyif create

# 5. Create VMs (see docs/PRACTICAL_TUTORIALS.md #5.2 & docs/VM_CREATION.md)
bash scripts/create_vms.sh

# 6. Run Flask app
python app.py
```

Then open **http://127.0.0.1:5000** in your browser.

### Learn the Implementation

👉 **Start with**: [docs/PRACTICAL_TUTORIALS.md](docs/PRACTICAL_TUTORIALS.md)

This guide shows you exactly how to:
- Configure networks (section 5.1)
- Set up VMs (section 5.2)
- Write Metasploit scripts (section 5.3)
- Implement Flask routes (section 5.4)
- Create automation scripts (section 5.5)

## 📁 Project Structure

```
mini-labkeeper/
├── app.py                       # Flask application & routes
├── requirements.txt             # Python dependencies
├── status.json                  # VM state & attack results
├── .env                         # Configuration (VBOXMANAGE, SSH credentials)
├── .gitignore                   # Git exclusions
├── journal.md                   # Internship progress notes
├── README.md                    # This file
│
├── templates/
│   ├── base.html               # Base Bootstrap 5 template with navbar
│   ├── dashboard.html          # Main dashboard - VM cards & controls
│   └── logs.html               # Attack logs viewer with auto-refresh
│
├── scripts/
│   ├── create_vms.sh           # VirtualBox VM setup automation
│   ├── create_vms.ps1          # PowerShell version for Windows
│   └── run_attack.sh           # Attack execution - calls msfconsole
│
├── msf/
│   └── ms17_010.rc             # Metasploit resource script (automated)
│
├── logs/
│   ├── first_attack.txt        # Example: manual exploitation output
│   └── latest.txt              # Latest attack transcript (generated)
│
└── docs/
    ├── README.md
    ├── VBOX_SETUP.md           # VirtualBox installation & setup
    ├── VM_CREATION.md          # Detailed VM creation steps
    ├── API_DOCUMENTATION.md    # Flask REST API reference
    ├── USER_GUIDE.md           # End-user workflow guide
    ├── TECHNICAL_REPORT.md     # Architecture & design
    ├── WEEK1_SUMMARY.md        # Week 1 infrastructure setup
    ├── WEEK3_SSH_SETUP.md      # SSH configuration guide
    ├── WEEK4_FLASK_PROTOTYPE.md # Flask implementation guide
    ├── INTEGRATION_GUIDE.md    # Part 5 - Attack integration details
    └── DEMO_GUIDE.md           # End-to-end demo walkthrough
```

## 🔗 API Endpoints

### Dashboard & Status
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/` | Dashboard with VM cards & attack panel |
| GET | `/api/vms` | JSON: VM status & configuration |
| GET | `/health` | Health check endpoint |

### VM Control via Flask
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/vm/<name>/start` | Start VM (headless) |
| POST | `/vm/<name>/stop` | Stop VM gracefully (ACPI) |
| POST | `/vm/<name>/kill` | Force stop VM (poweroff) |

### Exploitation & Logs
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/lab/attack` | Trigger MS17-010 attack via subprocess |
| GET | `/log` | View latest attack logs (logs/latest.txt) |

For request/response formats, see [docs/API_DOCUMENTATION.md](docs/API_DOCUMENTATION.md)

## 🎯 Project Phases

### Phase 1-2 (Infrastructure)
✅ VirtualBox setup + Host-Only network + 3 VMs created

### Phase 3 (Exploitation)
✅ Metasploit MS17-010 script created + manual testing  
✅ SSH automation for remote Metasploit execution

### Phase 4 (Web Framework) 
✅ Flask app with routes for VM control + Bootstrap dashboard  
✅ 3 HTML templates (base, dashboard, logs)

### **Phase 5 (Integration)** ⭐ PREVIOUS - NOW COMPLETE
✅ `/lab/attack` route calls `run_attack.sh` via subprocess  
✅ Output captured to `logs/latest.txt`  
✅ Attack metadata saved to `status.json`  
✅ `/log` route displays logs in `<pre>` tag  
✅ Auto-refresh logs every 10 seconds  
✅ End-to-end demo working (VM → Attack → Logs)

### **Phase 6 (Hardening & Documentation)** ⭐ CURRENT - IN PROGRESS
🔄 Enhanced error handling for VM lifecycle (start/stop/kill)  
🔄 Metasploit presence detection on attack route  
🔄 SMB service reachability check before exploitation  
✅ User-friendly error messages with actionable guidance  
🔄 Final documentation review and completion  
⏳ PDF export setup with Pandoc  
⏳ Demo video recording with OBS Studio  
⏳ Git tag v1.0 for final release

---

## 🚀 Part 5: Running the Complete Integration

### Prerequisites
- Flask app running: `python app.py`
- 3 VMs created in VirtualBox
- SSH configured on Kali (see [docs/WEEK3_SSH_SETUP.md](docs/WEEK3_SSH_SETUP.md))
- Metasploit installed on Kali

### Step 1: Start Flask Dashboard

```powershell
# Activate venv
cd "D:\Semestre 2\stage\mini-labkeeper"
.\venv\Scripts\Activate.ps1

# Install dependencies (if not already)
pip install -r requirements.txt

# Start Flask
python app.py
```

**Output**:
```
2026-03-26 21:12:18,606 - __main__ - INFO - Running on http://127.0.0.1:5000
2026-03-26 21:12:18,649 - werkzeug - INFO - Press CTRL+C to quit
```

### Step 2: Open Dashboard

Browser: http://127.0.0.1:5000

**Displays**:
- 3 VM cards (Windows10, Kali, Android) with status badges
- Start / Stop / Kill buttons for each VM
- MS17-010 attack section with "Execute Attack Now" button

### Step 3: Start VMs

1. Click **Start** button for Windows10
2. Wait 30 seconds for boot
3. Click **Start** button for Kali
4. Wait 30 seconds for boot
5. Verify both show **RUNNING** status

### Step 4: Execute Attack

1. Scroll to "MS17-010 (EternalBlue) Exploitation" section
2. Verify both VMs show RUNNING status ✓
3. Click **"Execute Attack Now"**
4. Confirm dialog: "Execute MS17-010 attack?"
5. Watch loading spinner...

**Behind the scenes**:
```python
# app.py /lab/attack route:
1. Check Windows10 state = "running"
2. Check Kali state = "running"
3. Execute: subprocess.run(['bash', 'scripts/run_attack.sh'], timeout=300)
4. Capture stdout/stderr
5. Write to logs/latest.txt
6. Update status.json with attack metadata
7. Return JSON response to frontend
```

### Step 5: View Results

After 5-10 seconds, page redirects to **`/log`**

**Displays**:
```
==================================================
MS17-010 EternalBlue - Detailed Attack Log
==================================================

Start Time: 2026-03-26T21:15:00.123456
End Time: 2026-03-26T21:15:45.654321
Total Duration: 45.53 seconds
Return Code: 0
Status: SUCCESS ✓

==================================================
--- STDOUT / Attack Output ---
==================================================
[*] Metasploit Framework initialization...
[*] Module search: /root/.msf4/modules
[+] *** Meterpreter session 1 opened ***
[+] Session in background type 'sessions -i 1' to interact
[*] Meterpreter session established
```

### Step 6: Download & Cleanup

1. Click **"Download Logs"** button
   - Saves: `attack_logs_2026-03-26.txt`

2. Return to dashboard
3. Click **Stop** on both VMs
4. Verify both show **STOPPED** status

---

## 🔧 Part 6: Enhanced Error Handling & Hardening

### Overview

Phase 6 introduces comprehensive error handling throughout the application to provide users with clear, actionable error messages and prevent common mistakes.

**Key Improvements:**

✅ **VM Lifecycle Error Handling**
- Pre-execution state verification (prevents "already running" errors)
- User-friendly error messages with guidance
- Better error parsing and logging

✅ **Attack Route Pre-Flight Checks**
- Metasploit Framework presence detection
- Windows10 SMB service (port 445) reachability check
- Clear guidance for missing prerequisites

✅ **Enhanced Error Messages**
- `user_message`: Non-technical, actionable guidance
- `message`: Technical error description
- `error`: Raw error output for debugging
- `technical_details`: Advanced troubleshooting info

✅ **Improved Frontend**
- Error messages with emojis for clarity (⚠️, ✅, ❌)
- Auto-dismissing alerts
- Technical details logged to console for developers

### Running Part 6 Features

All error handling is **automatic** - no configuration needed:

1. **Start Flask app** (as usual):
   ```powershell
   python app.py
   ```

2. **Open Dashboard**: http://127.0.0.1:5000

3. **Test Error Handling**:
   - Click "Start" on an already-running VM → Get friendly error
   - Try attack without starting VMs → Clear guidance to start them first
   - Try attack without Metasploit → Installation instructions provided

### Detailed Error Handling Guide

👉 See [docs/ERROR_HANDLING.md](docs/ERROR_HANDLING.md) for:
- Complete error scenario documentation
- User-friendly message examples
- Troubleshooting common errors
- Logging & debugging tips

---

## 📚 Comprehensive Documentation

| Document | Purpose | Read When |
|----------|---------|-----------|
| [PRACTICAL_TUTORIALS.md](docs/PRACTICAL_TUTORIALS.md) | Hands-on implementation | Setting up from scratch |
| [INTEGRATION_GUIDE.md](docs/INTEGRATION_GUIDE.md) | Part 5 detailed guide | Understanding attack automation |
| [DEMO_GUIDE.md](docs/DEMO_GUIDE.md) | End-to-end walkthrough | Running a 10-minute demo |
| [ERROR_HANDLING.md](docs/ERROR_HANDLING.md) | Part 6 error handling guide | Troubleshooting errors & edge cases |
| [API_DOCUMENTATION.md](docs/API_DOCUMENTATION.md) | REST API reference | Developing/testing routes |
| [WEEK3_SSH_SETUP.md](docs/WEEK3_SSH_SETUP.md) | SSH configuration | Setting up SSH on Kali |
| [WEEK4_FLASK_PROTOTYPE.md](docs/WEEK4_FLASK_PROTOTYPE.md) | Flask implementation | Understanding Flask code |
| [VBOX_SETUP.md](docs/VBOX_SETUP.md) | VirtualBox installation | Installing VirtualBox |
| [VM_CREATION.md](docs/VM_CREATION.md) | VM setup steps | Creating individual VMs |
| [TECHNICAL_REPORT.md](docs/TECHNICAL_REPORT.md) | Architecture & design | Deep dive into design |

---

## 🧪 Testing the Integration

### Test 1: Verify API Endpoints

```bash
# Check dashboard loads
curl http://127.0.0.1:5000/

# Check VM status JSON
curl http://127.0.0.1:5000/api/vms

# Check health endpoint
curl http://127.0.0.1:5000/health
```

### Test 2: Manual Attack (via cURL)

```bash
# Prerequisites: Windows10 and Kali must be RUNNING

# Trigger attack
curl -X POST http://127.0.0.1:5000/lab/attack

# Response (success):
{
  "status": "success",
  "returncode": 0,
  "output": "[*] Metasploit...\n[+] Session...",
  "error": ""
}

# Response (failure - VMs not running):
{
  "status": "error",
  "message": "Target VM (Windows10) must be running"
}
```

### Test 3: Check Logs

```bash
# View latest attack transcript
cat logs/latest.txt

# View status file
cat status.json
```

### Test 4: Full End-to-End Demo

Follow [DEMO_GUIDE.md](docs/DEMO_GUIDE.md) for step-by-step walkthrough (10 minutes).

---

## 🛠️ Troubleshooting

### Problem: "Attack script not found"

**Solution**:
```powershell
# Verify file exists
Test-Path "D:\Semestre 2\stage\mini-labkeeper\scripts\run_attack.sh"

# Make executable (if on Unix)
chmod +x scripts/run_attack.sh
```

### Problem: "Target VM must be running"

**Solution**:
```powershell
# Start VMs via CLI
VBoxManage startvm Windows10 --type headless
VBoxManage startvm Kali --type headless

# Wait 30 seconds
Start-Sleep -Seconds 30

# Verify via dashboard or CLI
VBoxManage list runningvms
```

### Problem: SSH permission denied

**Solution**:
```bash
# On Kali VM
sudo systemctl restart ssh

# Test SSH from Windows
ssh kali@192.168.56.20 "whoami"
# Should output: kali
```

### Problem: Timeout after 5 minutes

**Solution**:
- Check if Metasploit is still running: `ps aux | grep msf`
- Increase timeout in `app.py` line 325 if needed
- Verify Windows10 SMB is accessible: `nmap -p 445 192.168.56.10`

For more troubleshooting, see [DEMO_GUIDE.md - Troubleshooting](docs/DEMO_GUIDE.md#troubleshooting-during-demo)

---

## 📊 Project Deliverables Checklist

### Phase 5 Deliverables ✅ COMPLETE

- ✅ `/lab/attack` route executes `run_attack.sh` via subprocess
- ✅ Attack script called with proper timeout (300 seconds)
- ✅ stdout/stderr captured to `logs/latest.txt`
- ✅ File format: Start time, end time, duration, return code, output
- ✅ `status.json` updated with attack metadata (date, success, duration)
- ✅ `/log` route renders `logs/latest.txt` in `<pre>` tag
- ✅ Logs page auto-refreshes every 10 seconds
- ✅ Download button available for log export
- ✅ Frontend shows loading spinner during attack
- ✅ Error handling for failed/timeout attacks
- ✅ Error page if VMs not running
- ✅ End-to-end demo working perfectly
- ✅ README.md complete with full instructions
- ✅ Integration guide created ([INTEGRATION_GUIDE.md](docs/INTEGRATION_GUIDE.md))
- ✅ Demo walkthrough guide created ([DEMO_GUIDE.md](docs/DEMO_GUIDE.md))

### Phase 6 Deliverables 🔄 IN PROGRESS

- ✅ VM start/stop/kill route error handling with pre-execution state checks
- ✅ Metasploit Framework presence detection on `/lab/attack`
- ✅ SMB service (port 445) reachability check before exploitation
- ✅ User-friendly error messages with actionable guidance
- ✅ User message field in all API responses
- ✅ Enhanced dashboard JavaScript for error message display
- ✅ Comprehensive error handling documentation ([ERROR_HANDLING.md](docs/ERROR_HANDLING.md))
- 🔄 Final documentation review (README, DEMO_GUIDE, etc.)
- ⏳ Pandoc setup for PDF export
- ⏳ OBS Studio video capture preparation
- ⏳ Git tag v1.0 creation
- ⏳ Final report generation

### General Infrastructure ✅ FIXED

- **No Internet**: VMs are isolated on a Host-Only network for safety
- **Snapshot Reset**: Run attacks, then revert snapshots to reset VMs
- **Kali Admin Required**: Metasploit needs sudo privileges (configured via sudoers)

## 🐛 Troubleshooting

Common issues are documented in [docs/USER_GUIDE.md#troubleshooting](docs/USER_GUIDE.md).

## 📝 Journal & Progress Tracking

See **journal.md** for daily notes, blockers, and solutions encountered during development.

## 📄 License

Educational project - Reference security training material only.

## 👤 Author

Feriel (Internship - March 2026)

---

**Last Updated**: 2026-03-26  
**Status**: Week 1 - Foundation Setup  
**Next Milestone**: Complete VirtualBox & network configuration
