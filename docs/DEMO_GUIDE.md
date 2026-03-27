# End-to-End Demo: Mini-LabKeeper in Action

Complete walkthrough for executing the MS17-010 attack from the dashboard.

## Demo Scenario

**Objective**: Demonstrate point-and-click MS17-010 exploitation using the Flask web dashboard.

**Time**: ~10 minutes  
**Prerequisites**: 
- Flask running on http://127.0.0.1:5000
- VirtualBox with 3 VMs ready
- SSH configured on Kali
- 2 GB free RAM (to run all VMs simultaneously)

---

## Phase 1: Setup (2 minutes)

### Step 1.1: Verify Flask is Running

```powershell
# Terminal output should show:
# Running on http://127.0.0.1:5000
# Press CTRL+C to quit

# Browser: Open http://127.0.0.1:5000
```

✅ **Dashboard loads** with 3 VM cards showing **STOPPED** status.

### Step 1.2: Verify SSH on Kali

Open a separate terminal and test SSH:

```powershell
# Windows PowerShell
ssh -t kali@192.168.56.20 "whoami"

# Expected output:
# kali
```

✅ **SSH connection successful** - Kali is reachable.

### Step 1.3: Verify Metasploit on Kali

```bash
# In SSH session on Kali
msfconsole --version

# Expected output:
# Framework Version: 6.x.x
```

✅ **Metasploit installed** and available.

---

## Phase 2: Start Virtual Machines (2 minutes)

### Step 2.1: Start Windows10 (Target)

1. Browser: Open http://127.0.0.1:5000
2. Find **"Windows 10 (Target)"** card
3. Click **"Start"** button
4. Wait 30 seconds...

✅ **Windows10 status changes to RUNNING** (green badge)

### Step 2.2: Start Kali (Attacker)

1. Find **"Kali Linux (Attacker)"** card
2. Click **"Start"** button
3. Wait 30 seconds...

✅ **Kali status changes to RUNNING** (green badge)

### Step 2.3: Verify Both Running

Screenshot:
```
┌─────────────────────────────────────┐
│ 🖥️ Virtual Lab Dashboard            │
├─────────────────────────────────────┤
│                                     │
│ ┌──────────────────┐ ┌────────────┐ │
│ │ 🪟 Windows 10    │ │ 🐧 Kali    │ │
│ │ RUNNING ✓        │ │ RUNNING ✓  │ │
│ │                  │ │            │ │
│ │ [Start] [Stop]   │ │[Start][Stop]│ │
│ └──────────────────┘ └────────────┘ │
│                                     │
│ ┌──────────────────┐                │
│ │ 📱 Android       │                │
│ │ STOPPED          │                │
│ └──────────────────┘                │
│                                     │
└─────────────────────────────────────┘
```

---

## Phase 3: Execute Attack (3 minutes)

### Step 3.1: Verify Prerequisites

Check the attack section shows:
```
⚡ MS17-010 (EternalBlue) Exploitation

✓ Target: Windows 10 (192.168.56.10) - RUNNING
✓ Attacker: Kali Linux (192.168.56.20) - RUNNING

Requirements:
✓ Windows10 VM must be in RUNNING state
✓ Kali VM must be in RUNNING state
✓ Network connectivity verified
✓ SSH authentication configured
```

### Step 3.2: Launch Attack

1. Scroll down to **"MS17-010 Attack"** section
2. Click **"Execute Attack Now"** button
3. Confirmation dialog appears:
   ```
   Execute MS17-010 attack? Ensure both VMs are RUNNING!
   [Cancel] [OK]
   ```
4. Click **"OK"**

### Step 3.3: Monitor Progress

1. **Loading Spinner** appears (animated circle)
2. Dashboard shows: `Processing...`
3. Flask logs in terminal show:
   ```
   2026-03-26 21:15:00 - Attack initiated from dashboard
   2026-03-26 21:15:01 - Starting VM: Windows10 (check)
   2026-03-26 21:15:01 - Starting VM: Kali (check)
   2026-03-26 21:15:02 - Executing: bash scripts/run_attack.sh
   ... (Metasploit output) ...
   2026-03-26 21:15:45 - Attack completed in 43.2 seconds
   ```

### Step 3.4: Success Alert

After 5-10 seconds:
```
✅ Attack executed successfully! Check logs for details.
```

Dashboard automatically redirects to **`/log`** page.

---

## Phase 4: View Results (2 minutes)

### Step 4.1: Attack Logs Display

**URL**: http://127.0.0.1:5000/log

**Content**:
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
[*] Exploit data folder     : /usr/share/metasploit-framework/modules/...)
[*] Module search folder    : /root/.msf4/modules
...
[+] ***     Meterpreter session 2 was created     ***
[+] Session in background, type "sessions -i 2" to interact
[*] Meterpreter session established (192.168.56.20 -> 192.168.56.10:445)

==================================================
--- STDERR / Error Messages ---
==================================================
(No errors)

==================================================
End of Log
==================================================
```

### Step 4.2: Download Logs

Click **"Download Logs"** button (bottom-right)
- File saved: `attack_logs_2026-03-26.txt`

### Step 4.3: Return to Dashboard

Click **"Back to Dashboard"** link (bottom-left)

---

## Phase 5: Cleanup (1 minute)

### Step 5.1: Stop Virtual Machines

1. Return to dashboard: http://127.0.0.1:5000
2. For each running VM:
   - Click **"Stop"** button
   - VM transitions to STOPPED status
   - Wait 10 seconds

### Step 5.2: Verify Cleanup

All VMs should show:
```
STOPPED (red badge)
```

### Step 5.3: Check Status File

Open `status.json`:
```json
{
  "last_attack": {
    "date": "2026-03-26T21:15:45.654321",
    "success": true,
    "duration": 45.53
  },
  "vms": {
    "Windows": {"status": "stopped"},
    "Kali": {"status": "stopped"}
  }
}
```

---

## Troubleshooting During Demo

### Problem: Dashboard won't load

```powershell
# Check Flask is running
# (Terminal should show "Running on http://127.0.0.1:5000")

# If not, start it:
cd "D:\Semestre 2\stage\mini-labkeeper"
.\venv\Scripts\Activate.ps1
python app.py
```

### Problem: VMs won't start

```powershell
# Check VirtualBox is running
VBoxManage list vms

# Start manually
VBoxManage startvm Windows10 --type headless
VBoxManage startvm Kali --type headless

# Wait 30 seconds
Start-Sleep -Seconds 30

# Verify
VBoxManage list runningvms
```

### Problem: SSH connection fails

```bash
# From Windows
ssh kali@192.168.56.20

# If fails, on Kali VM manually:
sudo systemctl status ssh
sudo systemctl start ssh

# Test password auth
ssh kali@192.168.56.20 -o PreferredAuthentications=password
```

### Problem: Dashboard shows "Attack script not found"

```powershell
# Verify file exists
Test-Path "D:\Semestre 2\stage\mini-labkeeper\scripts\run_attack.sh"

# If missing, check git status
cd "D:\Semestre 2\stage\mini-labkeeper"
git status
```

### Problem: Attack takes >5 minutes (timeout)

```bash
# Metasploit may be hung
ssh kali@192.168.56.20
ps aux | grep msf

# Kill if needed
pkill -9 msfconsole

# Check Windows10 is vulnerable
nmap -p 445 192.168.56.10
```

---

## Demo Script (for presentation)

**Narrator**: "Watch as I exploit MS17-010 from a web dashboard..."

1. **[60 sec]** Open browser to http://127.0.0.1:5000
   - "Here's the Flask dashboard with 3 VMs stopped."

2. **[60 sec]** Click Start buttons
   - "Starting Windows 10 target and Kali attacker VM..."
   - *Wait for status to change*

3. **[30 sec]** Scroll to attack section
   - "Now I'll execute the MS17-010 attack..."

4. **[120 sec]** Click "Execute Attack" and wait
   - "The dashboard triggers run_attack.sh..."
   - "Which SSH's to Kali..."
   - "Which runs Metasploit with the exploit..."
   - "Targeting Windows 10 on port 445..."

5. **[60 sec]** View logs
   - "Here we see the attack transcript"
   - "Showing the successful Meterpreter session"
   - "Download button available for documentation"

6. **[30 sec]** Stop VMs
   - "Finally, cleanup by stopping the VMs"
   - "All automated through the dashboard!"

**Total Time**: ~6 minutes

---

## Key Concepts Demonstrated

✅ **Virtualization**: Three isolated VMs with proper networking  
✅ **Web Framework**: Flask routes for VM and attack control  
✅ **Automation**: Subprocess integration for attack execution  
✅ **Logging**: Captured output stored and displayed  
✅ **Responsive UI**: Bootstrap dashboard with AJAX  
✅ **Cybersecurity**: MS17-010 exploitation in controlled lab  
✅ **DevOps**: End-to-end workflow from UI to VMware to payload

---

## Session Recording (Optional)

For video documentation:
```bash
# On Windows with FFmpeg
ffmpeg -f gdigrab -r 30 -i desktop demo.mp4

# Or use OBS Studio (free, open source)
```

Duration: 6-10 minutes of demo footage

---

## Sign-Off

**Demo Status**: ✅ Complete  
**Learning Outcomes Achieved**: MS17-010 exploitation automated and web-accessible  
**Next Step**: Production deployment or advanced features

---

**Author**: Feriel  
**Date**: 2026-03-26  
**Version**: 1.0
