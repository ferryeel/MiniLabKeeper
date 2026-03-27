# Part 5: Automatic Attack Integration

Complete end-to-end guide for integrating MS17-010 exploitation through the Flask web dashboard.

## Overview

Part 5 connects all components:
- **Frontend** (Flask routes + HTML templates)
- **Backend** (subprocess automation + VBoxManage)
- **Exploitation** (run_attack.sh + Metasploit)
- **Storage** (logs + status.json)

## Architecture Diagram

```
User Dashboard (Browser)
         ↓ (HTTP POST /lab/attack)
    Flask Route Handler
         ↓ (subprocess.run)
    run_attack.sh Script
         ↓ (SSH)
    Kali Linux VM
         ↓ (msfconsole)
    Metasploit Framework
         ↓ (SMB 445)
    Windows 10 Target VM
         
    Results Flow:
    stdout/stderr → logs/latest.txt
    attack metadata → status.json updated
    UI refreshes → /log viewer displays
```

## 1. Flask Integration Points

### Route: `/lab/attack` (POST)

**Location**: `app.py` lines 301-355

**Responsibilities**:
```python
@app.route('/lab/attack', methods=['POST'])
def attack():
    """Trigger MS17-010 exploitation"""
    
    # 1. Validate VMs are running
    # 2. Check attack script exists
    # 3. Execute run_attack.sh via subprocess
    # 4. Capture stdout/stderr
    # 5. Save to logs/latest.txt
    # 6. Update status.json
    # 7. Return JSON response
```

**Request/Response**:
```javascript
// Request (from dashboard)
POST /lab/attack HTTP/1.1
Content-Type: application/json

// Response (success)
{
  "status": "success",
  "returncode": 0,
  "output": "...",
  "error": ""
}

// Response (failure)
{
  "status": "error",
  "message": "Target VM (Windows10) must be running"
}
```

### Route: `/log` (GET)

**Location**: `app.py` lines 358-373

**Responsibilities**:
```python
@app.route('/log')
def view_log():
    """View attack logs"""
    # 1. Read logs/latest.txt
    # 2. Render in logs.html <pre> tag
    # 3. Enable auto-refresh (10 seconds)
```

## 2. Attack Execution Flow

### Step-by-Step Process

```
1. User clicks "Execute Attack Now" on dashboard
   ↓
2. JavaScript sends POST /lab/attack
   ↓
3. Flask verifies prerequisites:
   - Windows10 VM state = "running"
   - Kali VM state = "running"
   - scripts/run_attack.sh exists
   ↓
4. Execute: bash scripts/run_attack.sh
   ├── Detects VBoxManage location
   ├── Verifies network connectivity
   ├── Transfers ms17_010.rc to Kali via SCP
   ├── Executes msfconsole -r /path/to/ms17_010.rc
   ├── Waits up to 5 minutes
   └── Returns stdout + stderr
   ↓
5. Capture output:
   ├── Write to logs/latest.txt
   ├── Update status.json:
   │   {
   │     "last_attack": {
   │       "date": "2026-03-26T21:15:00",
   │       "success": true,
   │       "duration": 45.2,
   │       "returncode": 0
   │     }
   │   }
   └── Return JSON to frontend
   ↓
6. Frontend processes response:
   ├── Hide loading spinner
   ├── Show success/error alert
   ├── Redirect to /log after 2 seconds
   └── Display attack results
```

## 3. Subprocess Pattern in Flask

### Safe Command Execution

```python
import subprocess

def run_command(cmd, timeout=30):
    """Execute command safely"""
    try:
        result = subprocess.run(
            cmd,
            capture_output=True,      # Capture stdout/stderr
            text=True,                # Return as strings
            timeout=timeout,          # Prevent hangs
            shell=False               # Security: no shell injection
        )
        
        return {
            'success': result.returncode == 0,
            'output': result.stdout,
            'error': result.stderr,
            'returncode': result.returncode
        }
    except subprocess.TimeoutExpired:
        return {'error': 'Command timed out'}
    except Exception as e:
        return {'error': str(e)}
```

### Key Security Practices

✅ **Do**:
- Use `capture_output=True` to prevent stdout/stderr leakage
- Set `timeout` to prevent DoS
- Pass command as **list** (not string) for shell safety
- Validate user input
- Log all executions

❌ **Don't**:
- Use `shell=True` (allows shell injection)
- Ignore exceptions (may crash app)
- Leave timeouts unset (resource exhaustion)
- Log sensitive data (passwords, tokens)

## 4. Log Storage and Display

### File: `logs/latest.txt`

Format:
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
[*] Exploit data folder     : /usr/share/metasploit-framework/modules/exploits
[*] Module search folder    : /root/.msf4/modules
...
[+] Target exploited successfully!
[*] Meterpreter session opened (192.168.56.20:54321)

==================================================
--- STDERR / Error Messages ---
==================================================
(No errors)

==================================================
End of Log
==================================================
```

### File: `status.json`

Example:
```json
{
  "vms": {
    "Windows": {
      "name": "Windows10",
      "ip": "192.168.56.10",
      "status": "running"
    },
    "Kali": {
      "name": "Kali",
      "ip": "192.168.56.20",
      "status": "running"
    }
  },
  "last_attack": {
    "date": "2026-03-26T21:15:45.654321",
    "success": true,
    "duration": 45.53,
    "script_exit_code": 0
  }
}
```

## 5. Testing the Integration

### Test 1: Verify API Endpoints

```bash
# Check dashboard loads
curl http://127.0.0.1:5000/

# Check VM status
curl http://127.0.0.1:5000/api/vms

# Check logs endpoint
curl http://127.0.0.1:5000/log

# Check health
curl http://127.0.0.1:5000/health
```

### Test 2: Manual Attack Trigger

```bash
# Format: curl -X POST http://url/lab/attack
curl -X POST http://127.0.0.1:5000/lab/attack

# Response (on success):
{"status": "success", "returncode": 0, ...}

# Response (if VMs down):
{"status": "error", "message": "Target VM (Windows10) must be running"}
```

### Test 3: Visual Workflow

1. **Access Dashboard**
   - Browser: http://127.0.0.1:5000
   - See 3 VM cards with STOPPED status

2. **Start VMs**
   - Click "Start" buttons for Windows10 and Kali
   - Wait 30-60 seconds for boot
   - Verify status badges change to RUNNING

3. **Trigger Attack**
   - Click "Execute Attack Now" button
   - Confirm dialog appears
   - Loading spinner displays
   - Page redirects to /log after 2 seconds

4. **View Results**
   - Check /log page
   - Scroll through attack transcript
   - Download logs button available
   - Auto-refresh every 10 seconds

## 6. Prerequisites for Attack Success

### SSH Configuration on Kali

From the Flask app, the attack script tries to SSH to Kali at `192.168.56.20:22`.

**Setup (one-time on Kali)**:
```bash
# Enable SSH
sudo systemctl enable --now ssh

# Configure password auth (if no keys)
sudo sed -i 's/#PasswordAuthentication/PasswordAuthentication/' /etc/ssh/sshd_config
sudo systemctl restart ssh

# OR configure key auth
# Copy host public key to ~/.ssh/authorized_keys
```

**Verify from Windows**:
```powershell
# Test SSH connection
ssh kali@192.168.56.20 "whoami"
# Should output: kali
```

### Metasploit Installation on Kali

```bash
# Kali comes with Metasploit pre-installed
/usr/bin/msfconsole --version

# If needed, update:
sudo apt update && sudo apt install -y metasploit-framework
```

### Windows10 Preparation

```powershell
# On Windows10 VM, verify SMB is running
Get-Service -Name "LanmanServer" | Select Status

# Should output: Running
```

## 7. Troubleshooting

### Problem: "Attack script not found"

**Solution**:
```bash
# Verify file exists
ls -la scripts/run_attack.sh

# Make executable
chmod +x scripts/run_attack.sh
```

### Problem: "SSH: Permission denied"

**Solution**:
```bash
# On Kali VM
sudo systemctl restart ssh
ssh-keygen -t rsa -f ~/.ssh/id_rsa -N ""

# From Windows, copy key
cat ~/.ssh/id_rsa.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### Problem: "Target VM must be running"

**Solution**:
1. Check VirtualBox: `VBoxManage list runningvms`
2. Start VMs manually: `VBoxManage startvm Windows10 --type headless`
3. Wait 30 seconds, try again

### Problem: "Timeout after 5 minutes"

**Solution**:
- Attack may be in progress
- Check Kali: `ps aux | grep msfconsole`
- Increase timeout in `app.py` line 325 if needed

## 8. Expected Output

### Successful Attack Log

```
[*] 192.168.56.20 (192.168.56.20:4000) - Service "smb" detected
[*] 192.168.56.20 - Check Banner: Windows 7 Service Pack 1 - Embedded (7601)
[*] 192.168.56.20 - Selected Target: Windows 7 SP1
[*] 192.168.56.20 - Attempting to trigger the vulnerability...
[+] 192.168.56.20 - Exploit completed, but no session was created.
[*] 192.168.56.20:445 - Scanned 1 of 1 hosts (100% complete)
[*] Auxiliary module execution completed
[+] *** METERPRETER SESSION OPENED ***
[+] Session in background, type "sessions -i 1" to interact
```

**Status**: ✅ SUCCESS

### Failed Attack Log

```
[*] 192.168.56.20 (192.168.56.20:4000) - Service "smb" detected
[*] Unable to negotiate with target
[-] 192.168.56.20 - Exploit failed
```

**Status**: ❌ FAILED (Check Windows10 SMB, Kali SSH, network connectivity)

## 9. Real Python Reference

This integration follows patterns from:

📖 **Real Python**: "Using Subprocess in Flask"
- https://realpython.com/

Key concepts applied:
- **Safe subprocess execution** with timeouts
- **Output capture** without blocking
- **Error handling** with try/except
- **Logging** for debugging
- **Async patterns** via AJAX frontend

## 10. Deliverable Checklist

- ✅ `/lab/attack` route executes bash script
- ✅ `run_attack.sh` called via subprocess.run()
- ✅ stdout/stderr captured to `logs/latest.txt`
- ✅ `status.json` updated with attack metadata
- ✅ `/log` route displays `latest.txt` in `<pre>` tag
- ✅ Frontend shows loading spinner during attack
- ✅ Error handling for failed attacks
- ✅ Auto-refresh logs page every 10 seconds
- ✅ End-to-end demo working (VMs → Attack → Logs)
- ✅ README.md documentation complete

## Next Steps

After Part 5:
- **Part 6 (Optional)**: Production deployment (Gunicorn + nginx)
- **Part 7 (Optional)**: Advanced features (multiple VM profiles, custom payloads)
- **Part 8 (Optional)**: Security hardening (authentication, HTTPS)

## Quick Reference Commands

```bash
# Start Flask (with venv active)
python app.py

# Test health
curl http://127.0.0.1:5000/health

# View VMs via CLI
VBoxManage list vms

# View running VMs
VBoxManage list runningvms

# Start VM manually
VBoxManage startvm Windows10 --type headless

# Stop VM gracefully
VBoxManage controlvm Windows10 acpipowerbutton

# Force stop VM
VBoxManage controlvm Windows10 poweroff

# SSH to Kali
ssh kali@192.168.56.20

# Test Metasploit
msfconsole -v
```

---

**Author**: Feriel  
**Date**: 2026-03-26  
**Version**: 1.0  
**Status**: Complete ✅
