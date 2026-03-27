# Error Handling & Troubleshooting Guide

## Part 6 Implementation: Enhanced Error Handling

This document describes the comprehensive error handling system implemented in Mini-LabKeeper to provide users with clear, actionable error messages and prevent common mistakes.

## Table of Contents

1. [VM Lifecycle Error Handling](#vm-lifecycle-error-handling)
2. [Attack Route Error Handling](#attack-route-error-handling)
3. [User-Friendly Messages](#user-friendly-messages)
4. [Error Response JSON Format](#error-response-json-format)
5. [Troubleshooting Common Errors](#troubleshooting-common-errors)
6. [Logging & Debugging](#logging--debugging)

---

## VM Lifecycle Error Handling

### 1. VM Start (`/vm/<name>/start`)

**Enhanced Checks:**
- ✅ Pre-execution state verification
- ✅ Prevents "already running" errors
- ✅ Validates VBoxManage availability
- ✅ Includes boot guidance (30-second wait)

**Error Scenarios:**

#### Scenario: VM Already Running
```
User Action: Click "Start" on Windows10 while it's already running
Response:
{
  "success": false,
  "message": "VM \"Windows10\" is already running",
  "user_message": "VM is already running. No action needed.",
  "error": "VM state check failed: already running"
}
Status Code: 500
```

**User See:** Dashboard alert: "⚠️ VM is already running. No action needed."

#### Scenario: VBoxManage Not Found
```
Response:
{
  "success": false,
  "message": "VBoxManage command not found",
  "user_message": "VirtualBox management tool not found. Ensure VirtualBox is installed.",
  "error": "Command 'VBoxManage' not found in PATH"
}
```

**User See:** Dashboard alert: "⚠️ VirtualBox management tool not found..."
**Resolution:** Install VirtualBox or update VBOXMANAGE path in `.env`

### 2. VM Stop (`/vm/<name>/stop`)

**Enhanced Checks:**
- ✅ Pre-execution state verification
- ✅ Checks if VM already stopped
- ✅ Graceful ACPI shutdown signal
- ✅ Error parsing for specific failure modes

**Error Scenarios:**

#### Scenario: VM Already Stopped
```
User Action: Click "Stop" on Kali VM while it's already stopped
Response:
{
  "success": false,
  "message": "VM \"Kali\" is not running",
  "user_message": "VM is already stopped. No action needed.",
  "error": "VM state check failed: already stopped"
}
```

**User See:** Dashboard alert: "⚠️ VM is already stopped. No action needed."

#### Scenario: VM Not Found
```
Response:
{
  "success": false,
  "message": "VM \"InvalidName\" not found in VirtualBox",
  "user_message": "VM does not exist. Check the VM name.",
  "error": "VBoxManage error: Could not find a registered machine"
}
```

**Resolution:** Verify VM name in dashboard or VirtualBox GUI

### 3. VM Force Stop (`/vm/<name>/kill`)

**Enhanced Checks:**
- ✅ State verification before force stop
- ✅ Prevents redundant power-off commands
- ✅ Clear warning messages
- ✅ Graceful degradation

**Error Scenarios:**

#### Scenario: VM Already Stopped
```
Response:
{
  "success": false,
  "message": "VM \"Android\" is not running",
  "user_message": "VM is already stopped. No action needed.",
  "error": "Force stop cancelled: VM not running"
}
```

#### Scenario: Permission Denied
```
Response:
{
  "success": false,
  "message": "Permission denied when controlling VM",
  "user_message": "Insufficient permissions. Run Flask as Administrator.",
  "error": "Access denied: insufficient privileges"
}
Status Code: 500
```

---

## Attack Route Error Handling

### Route: `/lab/attack`

**Pre-Execution Checks** (in order):
1. ✅ Windows10 VM is running
2. ✅ Kali VM is running
3. ✅ Metasploit Framework installed on Kali
4. ✅ Windows10 SMB service (port 445) is reachable
5. ✅ Attack script exists

### 1. Target VM Not Running

```json
{
  "status": "error",
  "message": "Target VM (Windows10) must be running",
  "user_message": "Please start Windows10 from the dashboard and wait ~30 seconds for it to fully boot",
  "returncode": null
}
Status Code: 400
```

**User Sees:** 
```
⚠️ Attack error: Please start Windows10 from the dashboard and 
wait ~30 seconds for it to fully boot
```

**Resolution:**
1. Click "Start" button on Windows10 card
2. Wait 30 seconds for full boot
3. Retry attack

### 2. Attacker VM Not Running

```json
{
  "status": "error",
  "message": "Attacker VM (Kali) must be running",
  "user_message": "Please start Kali from the dashboard and wait ~20 seconds for it to fully boot",
  "returncode": null
}
Status Code: 400
```

**Resolution:**
1. Click "Start" button on Kali card
2. Wait 20 seconds for full boot
3. Retry attack

### 3. Metasploit Not Installed

```json
{
  "status": "error",
  "message": "Metasploit Framework not installed on Kali VM",
  "user_message": "Metasploit is not installed. SSH to Kali and run: apt update && apt install -y metasploit-framework",
  "technical_details": "msfconsole check failed: /bin/sh: 1: msfconsole: not found",
  "returncode": null
}
Status Code: 400
```

**User Sees:**
```
⚠️ Attack error: Metasploit is not installed. SSH to Kali and 
run: apt update && apt install -y metasploit-framework
```

**Resolution:**
1. SSH to Kali: `ssh root@192.168.56.20`
2. Run: `apt update && apt install -y metasploit-framework`
3. Wait for installation (~5-10 minutes)
4. Retry attack

### 4. SMB Service Not Reachable

```json
{
  "status": "error",
  "message": "SMB service (port 445) not reachable on Windows10 (192.168.56.10)",
  "user_message": "Windows10 SMB service is not responding. Ensure Windows10 is fully booted and the firewall allows SMB traffic.",
  "technical_details": "Port 445 connection test failed",
  "returncode": null
}
Status Code: 400
```

**User Sees:**
```
⚠️ Attack error: Windows10 SMB service is not responding. 
Ensure Windows10 is fully booted and the firewall allows SMB traffic.
```

**Resolution:**
1. Verify Windows10 is fully booted (wait another 30 seconds if needed)
2. Check Windows Firewall settings (SMB should be allowed)
3. Verify network connectivity: `ping 192.168.56.10` from host
4. If still failing, restart Windows10 VM
5. Retry attack

### 5. Attack Script Not Found

```json
{
  "status": "error",
  "message": "Attack script not found",
  "user_message": "System configuration error: run_attack.sh not found",
  "returncode": null
}
Status Code: 500
```

**Resolution:**
- Ensure `scripts/run_attack.sh` exists in project
- Check file permissions: `ls -la scripts/run_attack.sh`
- Verify Flask is running from correct project root

### 6. Attack Execution Error

```json
{
  "status": "failed",
  "message": "Attack script execution failed",
  "output": "[*] Initializing Metasploit...\n[!] Error: Invalid payload...",
  "error": "Stdin must be a tty (for sudo)",
  "returncode": 1,
  "user_message": "Attack encountered an error. Check logs for details."
}
Status Code: 500
```

**User Sees:**
```
⚠️ Attack error: Attack encountered an error. Check logs for details.
```

**Resolution:**
1. Click "View Attack Logs" button
2. Scroll to bottom to see exact error
3. Common issues:
   - Resource script syntax error → Check `msf/ms17_010.rc`
   - Network timeout → Check VM connectivity
   - Metasploit crash → Check Kali system resources
4. Review logs in: `logs/latest.txt`

---

## User-Friendly Messages

### Message Categories

#### ✅ Success Messages (Green)
```
✅ Started Windows10 VM
✅ Attack executed successfully! Check logs for details.
```

#### ⚠️ Warning Messages (Yellow/Orange)
```
⚠️ VM is already running. No action needed.
⚠️ Windows10 SMB service is not responding...
```

#### ❌ Error Messages (Red)
```
❌ Error: Command failed
❌ Error: System configuration error
```

### Message Structure

All API responses include:
- `user_message`: User-friendly explanation (always included)
- `message`: Technical message (for logging)
- `error`: Detailed error info (for debugging)
- `technical_details`: Extra debugging info (optional)

**Frontend Logic:**
```javascript
const errorMsg = data.user_message || data.message || data.error;
showAlert(`⚠️ ${errorMsg}`, 'danger');
```

---

## Error Response JSON Format

### Success Response
```json
{
  "success": true,
  "message": "VM Windows10 start signal sent",
  "user_message": "VM is starting (allow 30 seconds for boot)",
  "output": "Command executed",
  "error": ""
}
Status Code: 200
```

### Error Response
```json
{
  "success": false,
  "message": "Detailed technical message",
  "user_message": "User-friendly explanation",
  "error": "Raw error output",
  "technical_details": "Optional debugging info"
}
Status Code: 400 or 500
```

### Attack Response Format
```json
{
  "status": "success|failed|error",
  "returncode": 0,
  "output": "Attack script output",
  "error": "stderr output if any",
  "user_message": "User-friendly message"
}
Status Code: 200 or 400/500
```

---

## Troubleshooting Common Errors

### Issue: "VBoxManage command not found"

**Cause:** VirtualBox management tool not in PATH

**Solutions:**
1. Verify VirtualBox installed: `VBoxManage --version`
2. Update `.env` file:
   ```
   VBOXMANAGE=C:\Program Files\Oracle\VirtualBox\VBoxManage.exe
   ```
3. Restart Flask application
4. Verify: `echo $VBOXMANAGE` (or `$env:VBOXMANAGE` on Windows)

### Issue: "VM state check failed: already running"

**Cause:** VM is already in desired state

**Solutions:**
- ✅ This is normal: Dashboard prevents redundant operations
- No action needed: Use different button if wanting to change state

### Issue: "Metasploit Framework not installed on Kali VM"

**Cause:** msfconsole command not found on Kali

**Solutions:**
1. SSH to Kali: `ssh root@192.168.56.20`
2. Install: `apt update && apt install -y metasploit-framework`
3. Verify: `which msfconsole` (should output `/usr/bin/msfconsole`)
4. Retry attack

### Issue: "SMB service (port 445) not reachable"

**Cause:** Windows10 not fully booted or firewall blocking SMB

**Solutions:**
1. Wait 30-60 seconds for Windows10 full boot
2. Check firewall: Settings → Windows Defender → Allow SMB
3. Test connectivity: `ping 192.168.56.10` from host
4. If still failing, restart Windows10 VM
5. Verify: From Kali, `nmap -p 445 192.168.56.10`

### Issue: "SSH connection refused" (in logs)

**Cause:** Kali SSH service not running or credentials wrong

**Solutions:**
1. SSH to Kali: `ssh root@192.168.56.20`
2. Verify SSH running: `service ssh status`
3. Start if needed: `service ssh start`
4. Check credentials in `.env`:
   ```
   KALI_SSH_HOST=192.168.56.20
   KALI_SSH_USER=root
   KALI_SSH_PASS=toor
   ```
5. Test: `ssh root@192.168.56.20 'echo connected'`

### Issue: "Permission denied" running Flask

**Cause:** VirtualBox requires admin/elevated privileges

**Solutions on Windows:**
1. Run Python as Administrator
2. Or run Flask with: `python -m flask run` (elevated terminal)
3. Or create batch file to run as admin

**Solutions on Linux:**
1. Add user to vboxusers group: `sudo usermod -aG vboxusers $(whoami)`
2. Reboot or run: `newgrp vboxusers`
3. Verify: `VBoxManage list vms` (no sudo needed)

---

## Logging & Debugging

### Flask Application Logs

**Location:** `logs/` directory

**Log Files:**
- `app.log`: Flask application debug log
- `latest.txt`: Recent attack output

**Enable Debug Logging:**
```python
# In app.py
logger.setLevel(logging.DEBUG)
```

**View Logs:**
1. **In Dashboard:** Click "View Attack Logs" button
2. **In Terminal:**
   ```bash
   tail -f logs/latest.txt
   ```
3. **Full History:**
   ```bash
   cat logs/app.log | grep ERROR
   ```

### Common Log Messages

#### VM Start Success
```
2024-01-15 10:30:45 - INFO - VM Windows10 start initiated
2024-01-15 10:30:45 - DEBUG - VBoxManage output: VM "Windows10" is starting
2024-01-15 10:30:50 - INFO - VM Windows10 now in running state
```

#### Attack Pre-Check Success
```
2024-01-15 10:35:20 - INFO - Attack initiated from dashboard
2024-01-15 10:35:20 - DEBUG - Windows10 state: running
2024-01-15 10:35:20 - DEBUG - Kali state: running
2024-01-15 10:35:21 - INFO - Checking for Metasploit Framework on Kali...
2024-01-15 10:35:22 - INFO - Metasploit Framework verified on Kali
2024-01-15 10:35:23 - INFO - Checking Windows10 SMB connectivity...
2024-01-15 10:35:23 - INFO - Windows10 SMB service verified
```

#### Attack Execution
```
2024-01-15 10:35:25 - INFO - Executing attack script: .../scripts/run_attack.sh
2024-01-15 10:36:45 - INFO - Attack execution completed with return code: 0
2024-01-15 10:36:45 - INFO - Attack output (first 500 chars): [*] Starting Metasploit...
```

### Debugging Tips

1. **Enable Verbose Logging:**
   ```python
   logging.basicConfig(level=logging.DEBUG)
   ```

2. **Check Specific Route:**
   ```bash
   # Watch Flask logs
   tail -f logs/app.log | grep "attack"
   ```

3. **Test SSH Connectivity:**
   ```bash
   ssh -v root@192.168.56.20 'which msfconsole'
   ```

4. **Test SMB Reachability:**
   ```bash
   # From Kali VM
   nmap -p 445 192.168.56.10
   
   # From host
   timeout 5 bash -c "echo > /dev/tcp/192.168.56.10/445" && echo "open" || echo "closed"
   ```

5. **Check VirtualBox Status:**
   ```bash
   VBoxManage list vms
   VBoxManage showvminfo Windows10
   ```

---

## Summary

The enhanced error handling system in Mini-LabKeeper provides:

- ✅ **Preventive Checks:** Pre-execution state verification
- ✅ **Helpful Messages:** User-friendly vs. technical error details
- ✅ **Clear Guidance:** Actionable next steps for resolution
- ✅ **Comprehensive Logging:** Full audit trail for debugging
- ✅ **Network Validation:** Pre-flight checks before exploitation
- ✅ **Graceful Degradation:** Informative failures instead of crashes

This ensures users can quickly identify and resolve issues, making the lab environment robust and reliable for educational purposes.
