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
├── status.json                  # VM state & attack logs
├── journal.md                   # Internship progress notes
├── README.md                    # This file
├── .gitignore                   # Git exclusions
│
├── templates/
│   ├── base.html               # Base Bootstrap template
│   ├── dashboard.html          # Main dashboard view
│   └── logs.html               # Attack logs viewer
│
├── scripts/
│   ├── create_vms.sh           # VirtualBox VM setup
│   └── run_attack.sh           # Metasploit automation
│
├── msf/
│   └── ms17_010.rc             # Metasploit resource script
│
├── logs/
│   ├── first_attack.txt        # Manual exploitation transcript
│   └── latest.txt              # Latest attack output
│
└── docs/
    ├── VBOX_SETUP.md           # VirtualBox configuration guide
    ├── VM_CREATION.md          # Step-by-step VM creation
    ├── API_DOCUMENTATION.md    # Flask API endpoints
    ├── USER_GUIDE.md           # End-user guide
    └── TECHNICAL_REPORT.md     # Design & architecture
```

## 🔗 API Endpoints

### VM Management
- **GET** `/` — Display dashboard with VM status
- **POST** `/vm/<name>/start` — Start a VM
- **POST** `/vm/<name>/stop` — Stop a VM

### Exploitation
- **POST** `/lab/attack` — Trigger MS17-010 attack
- **GET** `/log` — View latest attack logs

### Details
See [docs/API_DOCUMENTATION.md](docs/API_DOCUMENTATION.md) for request/response formats.

## 📚 Comprehensive Documentation

Detailed guides for each phase of the project:

- **[PRACTICAL_TUTORIALS.md](docs/PRACTICAL_TUTORIALS.md)** ⭐ START HERE
  - 5.1 - Create Host-Only Network (vboxnet0)
  - 5.2 - Configure static IP on Kali
  - 5.3 - Write ms17_010.rc Metasploit script
  - 5.4 - Flask /lab/attack route implementation
  - 5.5 - Create run_attack.sh automation script
  - Debugging tips & troubleshooting

- **[VBOX_SETUP.md](docs/VBOX_SETUP.md)** - VirtualBox installation guide
  - Download & install VirtualBox 7
  - Extension Pack installation
  - Verify VT-x CPU virtualization
  - Create Host-Only network (detailed steps)
  - Download required ISO files

- **[VM_CREATION.md](docs/VM_CREATION.md)** - Step-by-step VM setup
  - Create Windows10 VM with network config
  - Create Kali Linux VM with Metasploit
  - Create Android-x86 VM (optional)
  - Configure static IPs
  - Test network connectivity
  - Create clean snapshots

- **[API_DOCUMENTATION.md](docs/API_DOCUMENTATION.md)** - REST API reference
  - All endpoints with examples
  - Request/response formats
  - Error codes & handling
  - Example workflows with curl

- **[USER_GUIDE.md](docs/USER_GUIDE.md)** - Complete workflow guide
  - Quick start (2 minutes)
  - Dashboard features explained
  - Step-by-step attack workflow
  - Troubleshooting FAQ
  - Advanced configuration

- **[TECHNICAL_REPORT.md](docs/TECHNICAL_REPORT.md)** - Architecture & design
  - System overview & diagrams
  - Design decisions & rationale
  - Implementation details
  - Known limitations
  - Future enhancements (v2)

## ⚠️ Important Limitations & Security Notes

- **Educational Use Only**: This lab simulates real attacks in a controlled environment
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
