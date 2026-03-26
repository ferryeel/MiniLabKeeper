# Mini-LabKeeper User Guide

## Quick Start (2 minutes)

### 1. Start the Dashboard
```bash
# Navigate to project directory
cd mini-labkeeper

# Activate Python environment
source venv/bin/activate  # Linux/macOS
# or
venv\Scripts\activate  # Windows

# Start Flask app
python app.py
```

Output:
```
 * Running on http://127.0.0.1:5000
 * Press CTRL+C to quit
```

### 2. Open in Browser
Go to **http://127.0.0.1:5000** in Chrome, Firefox, or Safari

### 3. Start VMs

Click **Start** buttons for:
1. Windows10 (target machine)
2. Kali (attacker machine)

Wait 1-2 minutes for both to boot.

### 4. Run Attack

Click **Execute Attack Now** button to trigger MS17-010 exploit

### 5. View Results

Click **View Latest Attack Logs** to see output

---

## Dashboard Features

### VM Management Cards

Each VM shows:
- **Status Badge** - Running (green) or Stopped (red)
- **IP Address** - Network configuration
- **Start/Stop Buttons** - Control VM state

**Status Indicators**:
- 🟢 **Running** - VM is powered on
- 🔴 **Stopped** - VM is powered off
- ⚪ **Unknown** - Connection lost

### Attack Control Panel

**Red section** with attack parameters:
- **Target**: Windows10 (192.168.56.10)
- **Attacker**: Kali Linux (192.168.56.20)
- **Exploit**: MS17-010 EternalBlue

**Last Attack Info** shows:
- Timestamp of last execution
- Success/failure status
- Execution duration

### Log Viewer

Shows detailed output from most recent attack:
- Timestamps
- Exploitation progress
- Payload delivery confirmation
- Shell/meterpreter session details

**Auto-refresh**: Updates every 10 seconds during active attacks

---

## Step-by-Step Workflow

### Scenario: Test MS17-010 Exploitation

#### Step 1: Check Initial Status
Application loads with all VMs in **Stopped** state

#### Step 2: Start Target VM (Windows10)
1. Find **Windows 10** card
2. Click **▶️ Start** button
3. Wait for status to change to **🟢 Running** (1-2 minutes)

#### Step 3: Start Attacker VM (Kali)
1. Find **Kali Linux** card
2. Click **▶️ Start** button
3. Wait for status to change to **🟢 Running**

#### Step 4: Verify Network
From command line on host:
```bash
ping 192.168.56.10  # Windows10
ping 192.168.56.20  # Kali
```
Both should respond with ~1ms latency

#### Step 5: Execute Attack
1. Scroll to **MS17-010 (EternalBlue)** section
2. Read warning about VM requirements
3. Click **🎯 Execute Attack Now**
4. Confirmation dialog appears
5. Click **OK** to proceed
6. Status message: "Attack execution started"

#### Step 6: Monitor Progress
Page auto-refreshes showing:
- Attack timer
- MSF console output
- Exploit payload delivery status
- Remote shell access confirmation

**Typical timeline**:
- 0-5 seconds: MSF initialization
- 5-15 seconds: Vulnerability scanner
- 15-30 seconds: Payload delivery
- 30-45 seconds: Shell establishment
- **Total**: ~45 seconds average

#### Step 7: Review Results
Click **📋 View Latest Attack Logs** to see:
```
=== MS17-010 EternalBlue Attack Log ===
Timestamp: 2026-03-26T14:30:45.123456
Duration: 45.67 seconds
Return Code: 0
Status: SUCCESS ✓

--- STDOUT ---
[*] Starting Metasploit...
[+] Vulnerability confirmed
[+] Payload sent to 192.168.56.10
[+] Meterpreter session established
[+] Remote code execution successful
```

#### Step 8: Cleanup
1. Click **⏹️ Stop** on both Windows10 and Kali cards
2. Wait for status to change to **🔴 Stopped**
3. VMs are now reset to "Clean" snapshot state

---

## Network Topology

```
┌─── Your Computer ─────────────────────┐
│                                        │
│  Flask Dashboard                       │
│  http://127.0.0.1:5000               │
│          │                             │
│          ├─ VBoxManage       │         │
│          │                   │         │
│  Host-Only Network:           │         │
│  192.168.56.0/24              │         │
│  │                            │         │
│  ├── Host (You):            │         │
│  │   192.168.56.1 ◄──────────┘         │
│  │                                      │
│  ├── Windows10♥ (vulnerable):          │
│  │   192.168.56.10 (target)            │
│  │                                      │
│  ├── Kali🐲 (attacker):                │
│  │   192.168.56.20 (exploit source)    │
│  │                                      │
│  └── Android📱 (monitor):              │
│      192.168.56.30                     │
│                                         │
└─────────────────────────────────────────┘
```

**Isolation**: Host-Only network prevents:
- VMs accessing your actual network
- External internet traffic from lab
- Port conflicts with real services

---

## Troubleshooting

### "VMs won't start"

**Problem**: Click Start, but VM status stays Stopped

**Solutions**:
1. Check VirtualBox is installed: `VBoxManage --version`
2. Verify VM exists: `VBoxManage list vms`
3. Check disk space: Need 40+ GB free
4. Try manual start: `VBoxManage startvm Windows10 --type headless`
5. Check Flask logs for errors

### "Can't ping VMs from host"

**Problem**: Network unreachable

**Solutions**:
1. Verify Host-Only adapter exists:
   ```bash
   VBoxManage list hostonlyifs
   ```
   Should show `vboxnet0` with IP `192.168.56.1`

2. Create it if missing:
   ```bash
   VBoxManage hostonlyif create
   VBoxManage hostonlyif ipconfig vboxnet0 --ip 192.168.56.1 --netmask 255.255.255.0
   ```

3. Check VM has 2 adapters:
   - Settings → Network → Adapter 1 (NAT) + Adapter 2 (Host-Only)

4. Verify static IPs inside VMs:
   ```bash
   # From Windows: ipconfig
   # From Kali: ip addr show
   ```

### "Attack fails with 'Permission denied'"

**Problem**: MSF execution fails on Kali

**Solutions**:
1. Verify Metasploit installed:
   ```bash
   # SSH into Kali
   msfconsole -v
   ```

2. Install if missing:
   ```bash
   sudo apt update
   sudo apt install -y metasploitframework
   ```

3. Check script permissions:
   ```bash
   chmod +x scripts/run_attack.sh
   chmod +x msf/ms17_010.rc
   ```

### "Attack runs but shows 'Connection refused'"

**Problem**: Metasploit can't reach Windows10

**Solutions**:
1. Verify both VMs are actually running (check VirtualBox GUI)
2. Ping from Kali to Windows:
   ```bash
   # SSH into Kali
   ping 192.168.56.10
   ```

3. Check firewall on Windows (should be disabled for lab):
   ```cmd
   netsh advfirewall show allprofiles
   ```

4. Verify SMB service running on Windows:
   ```cmd
   sc query | find "lanmanworkstation"
   ```

### "Flask dashboard won't start"

**Problem**: `python app.py` shows error

**Solutions**:
1. Check Flask is installed:
   ```bash
   pip list | grep Flask
   ```

2. Install requirements:
   ```bash
   pip install -r requirements.txt
   ```

3. Check port not in use:
   ```bash
   # Windows
   netstat -ano | find "5000"
   
   # Linux/macOS
   lsof -i :5000
   ```

4. Try different port:
   Edit `app.py` line: `app.run(port=8000)`

### "Logs not updating"

**Problem**: Attack completes but logs.html shows old content

**Solutions**:
1. Check `logs/latest.txt` file exists:
   ```bash
   ls -la logs/
   ```

2. Force browser refresh: **Ctrl+Shift+R** (hard refresh)

3. Check Flask permissions can write to logs/:
   ```bash
   ls -la logs/
   chmod 755 logs/
   ```

---

## FAQ

### Q: Can I run multiple attacks back-to-back?

**A**: Yes, but reset VMs between attacks:
1. Stop Windows10
2. Stop Kali
3. Each VM reverts to "Clean" snapshot automatically
4. Wait 30 seconds
5. Start again and run next attack

### Q: Can I modify the attack payload?

**A**: Yes! Edit `msf/ms17_010.rc`:
```
# Change payload type
set PAYLOAD windows/x64/meterpreter/bind_tcp

# Change listener port
set LPORT 5555

# Add post-exploitation modules
post/windows/gather/enum_logged_in_users
```

Then re-run attack via dashboard.

### Q: Can I use different target VMs?

**A**: Yes, edit `app.py` line ~25:
```python
VM_NAMES = ['Windows10', 'Kali', 'Android', 'Ubuntu']
```

And create the new VM via VirtualBox.

### Q: How do I reset to clean state?

**A**: Use VirtualBox snapshots:
```bash
# Revert Windows10 to "Clean" snapshot
VBoxManage snapshot Windows10 restore Clean

# Auto-done on stop if configured in Week 2
```

### Q: Can I capture network traffic?

**A**: Yes, use Wireshark:
1. Install Wireshark on host
2. Start capture on vboxnet0
3. Run attack
4. Analyze SMB/SMBv2/exploit packets

### Q: How do I add Docker/cloud VMs?

**A**: Future enhancement - requires:
- Docker VM support in VBoxManage
- Cloud API integration (AWS, Azure)
- Modified `subprocess` calls in Flask

---

## Advanced Configuration

### Change Attack Target IP

Edit `msf/ms17_010.rc`:
```bash
# Old
set RHOSTS 192.168.56.10

# New (if Windows on different IP)
set RHOSTS 192.168.56.15
```

### Adjust VM Resource Allocation

If experiencing performance issues:
```bash
# Increase RAM for Windows10
VBoxManage modifyvm Windows10 --memory 6144

# Increase vCPUs for Kali
VBoxManage modifyvm Kali --cpus 4
```

### Enable RDP Access to Windows

For debugging/inspection:
```bash
# Enable RDP on Windows via Flask route (future feature)
# Or manually:
VBoxManage modifyvm Windows10 --vrde on --vrdeport 3389

# Connect via RDP client
mstsc /v:localhost:3389
```

---

## Performance Tuning

| Parameter | Default | Recommendation |
|-----------|---------|-----------------|
| VM RAM | See table | +2GB if sluggish |
| Boot wait | 60 sec | Increase if timeout |
| Attack timeout | 300 sec | Increase to 600 for slow hosts |
| Log refresh | 10 sec | Decrease to 5 for real-time |

### Optimize Flask Performance
```python
# app.py - reduce log polling overhead
setInterval(refreshStatus, 10000)  # Change from 5 to 10 seconds
```

---

## Support

For issues not listed above:
1. Check `journal.md` for known blockers
2. Review `logs/latest.txt` for error messages
3. Check VirtualBox event logs: `~/.VirtualBox/VBoxLayout.log`
4. Search VirtualBox documentation: https://www.virtualbox.org/wiki/Documentation

---

**Version**: 1.0  
**Last Updated**: 2026-03-26  
**Status**: Initial release  
**Author**: Feriel
