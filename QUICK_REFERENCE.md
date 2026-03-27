# Quick Reference Card - Mini-LabKeeper Part 5

## 🚀 Start the Dashboard (30 seconds)

```powershell
cd "D:\Semestre 2\stage\mini-labkeeper"
.\venv\Scripts\Activate.ps1
python app.py
```

**→ Open**: http://127.0.0.1:5000

---

## ⚡ Running an Attack (5 minutes)

1. **Start VMs** (60 sec)
   - Click "Start" on Windows10 and Kali cards
   - Wait for status to change to "RUNNING"

2. **Execute Attack** (2 min)
   - Scroll to "MS17-010 (EternalBlue)" section
   - Click "Execute Attack Now"
   - Confirm dialog

3. **View Results** (30 sec)
   - Page redirects to `/log`
   - Scroll through attack transcript
   - Download logs button available

4. **Cleanup** (30 sec)
   - Return to dashboard
   - Click "Stop" on all running VMs

---

## 🔧 API Endpoints

| Method | Endpoint | Purpose |
|--------|----------|---------|
| GET | `/` | Dashboard |
| GET | `/api/vms` | VM status (JSON) |
| POST | `/vm/<name>/start` | Start VM |
| POST | `/vm/<name>/stop` | Stop VM |
| POST | `/vm/<name>/kill` | Force stop |
| POST | `/lab/attack` | Execute attack |
| GET | `/log` | View logs |
| GET | `/health` | Health check |

---

## 📋 Files Structure

```
mini-labkeeper/
├── app.py                    # Main Flask app
├── requirements.txt          # Dependencies
├── .env                      # Configuration
├── templates/
│   ├── base.html            # Base template
│   ├── dashboard.html       # Main dashboard
│   └── logs.html            # Logs viewer
├── scripts/
│   └── run_attack.sh        # Attack launcher
├── logs/
│   └── latest.txt           # Attack output
├── msf/
│   └── ms17_010.rc          # Metasploit config
└── docs/
    ├── INTEGRATION_GUIDE.md # Technical details
    ├── DEMO_GUIDE.md        # Demo script
    └── README.md            # Full documentation
```

---

## 🐛 Troubleshooting Quick Fixes

**Dashboard won't load**:
```powershell
# Restart Flask
Ctrl+C  # Stop current
python app.py  # Start again
```

**VMs won't start**:
```powershell
VBoxManage list vms  # Check VMs exist
VBoxManage startvm Windows10 --type headless
VBoxManage startvm Kali --type headless
```

**SSH fails**:
```bash
ssh kali@192.168.56.20  # Test connection
sudo systemctl restart ssh  # Restart SSH on Kali
```

**Attack times out**:
```bash
ssh kali@192.168.56.20
ps aux | grep msf  # Check if running
pkill -9 msfconsole  # Force kill if stuck
```

---

## 📚 Documentation Map

| Document | When to Read | Time |
|----------|-------------|------|
| README.md | Project overview | 5 min |
| DEMO_GUIDE.md | Running it | 10 min |
| INTEGRATION_GUIDE.md | Understanding it | 20 min |
| PART5_COMPLETION.md | Technical details | 30 min |

---

## ✅ Prerequisites Checklist

- [ ] VirtualBox 7+ installed with Extension Pack
- [ ] 3 VMs created (Windows10, Kali, Android)
- [ ] Host-Only network configured (192.168.56.0/24)
- [ ] SSH working on Kali: `ssh kali@192.168.56.20`
- [ ] Metasploit installed on Kali: `msfconsole --version`
- [ ] Python 3.12 with venv: `python --version`
- [ ] Flask running: `python app.py` (no errors)

---

## 🎯 Dashboard Features

### VM Cards
- Status badge (Running/Stopped/Error)
- IP address display
- Start/Stop/Kill buttons

### Attack Panel
- Prerequisite check
- Last attack info (date, success, duration)
- Execute button with confirmation

### Logs Page
- Auto-refresh every 10 seconds
- Download as .txt file
- Timestamp and return code

---

## 📊 Expected Output

### Success Attack Log
```
Start Time: 2026-03-26T21:15:00.123456
End Time: 2026-03-26T21:15:45.654321
Total Duration: 45.53 seconds
Return Code: 0
Status: SUCCESS ✓

[+] *** Meterpreter session 2 opened ***
[+] Session in background
```

### Failed Attack Log
```
Return Code: 1
Status: FAILED ✗

[-] 192.168.56.20 - Exploit failed
[*] Meterpreter session was not created
```

---

## 🔐 Security Notes

✅ Subprocess runs with timeout (prevents DoS)  
✅ Output is captured (prevents leakage)  
✅ Commands use list form (prevents shell injection)  
✅ Pre-flight VM checks (prevents invalid ops)

⚠️ For production: Add auth, HTTPS, rate limiting, audit logs

---

## 📞 Getting Help

1. **Flask won't start**
   → Check Flask installation: `pip install Flask==3.0.0`
   → Check Python version: `python --version` (should be 3.12+)

2. **VMs don't appear**
   → Check VirtualBox: `VBoxManage list vms`
   → Create VMs: See VM_CREATION.md

3. **Attack fails**
   → Check SSH: `ssh kali@192.168.56.20 "whoami"`
   → Check Metasploit: `msfconsole --version`
   → Check Windows10 SMB: `nmap -p 445 192.168.56.10`

4. **Want details**
   → See INTEGRATION_GUIDE.md for architecture
   → See DEMO_GUIDE.md for walkthrough
   → See PART5_COMPLETION.md for technical breakdown

---

## ⏱️ Typical Timings

| Task | Duration |
|------|----------|
| Start Flask | 2 seconds |
| Load dashboard | 1 second |
| Start Windows10 | 30 seconds |
| Start Kali | 30 seconds |
| Run attack | 30-120 seconds |
| View logs | 2 seconds |
| Stop all VMs | 30 seconds |
| **Total demo** | **~5 minutes** |

---

## 🎓 Learning Path

1. **Beginner**: Read README.md + follow DEMO_GUIDE.md
2. **Intermediate**: Study INTEGRATION_GUIDE.md + explore code
3. **Advanced**: Review PART5_COMPLETION.md + modify code
4. **Expert**: Deploy to production + add security hardening

---

**Last Updated**: 2026-03-26  
**Status**: ✅ Complete and Working  
**Ready for**: Education, demonstrations, lab use
