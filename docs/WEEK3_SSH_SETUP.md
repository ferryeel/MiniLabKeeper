# Week 3: SSH Setup for Automated Exploitation

## Overview

The `run_attack.sh` script requires SSH access from the Windows host to Kali Linux (192.168.56.20) to automatically trigger Metasploit attacks via Flask.

This guide walks through the complete SSH setup process.

## Part 1: Verify Kali SSH Server

### 1.1 Connect to Kali VM

Boot Kali from your VirtualBox machines list:

```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm Kali --type gui
```

Wait for Kali to fully boot (graphical login screen).

### 1.2 Enable SSH Server on Kali

Open a terminal in Kali (Super key → search "terminal" or use Ctrl+Alt+T).

```bash
# Check if SSH is installed
sudo apt update
sudo apt install -y openssh-server openssh-client

# Enable SSH to start on boot
sudo systemctl enable ssh
sudo systemctl start ssh

# Verify SSH is running
sudo systemctl status ssh
```

Expected output:
```
● ssh.service - OpenSSH server
     Loaded: loaded (/lib/systemd/system/ssh.service; enabled; vendor preset: disabled)
     Active: active (running)
```

### 1.3 Verify Network Connectivity

In Kali terminal, check IP address:

```bash
ip addr show eth1  # Host-Only adapter
```

Expected output:
```
inet 192.168.56.20/24
```

## Part 2: SSH Key Setup (Recommended)

### 2.1 Generate SSH Key on Windows Host

**Option A: PowerShell**

```powershell
# Generate key (press Enter to use default location)
ssh-keygen -t rsa -b 4096 -f "$env:USERPROFILE\.ssh\id_rsa" -N ""

# Verify key created
ls "$env:USERPROFILE\.ssh\"
```

**Option B: WSL/Git Bash**

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""
cat ~/.ssh/id_rsa.pub
```

### 2.2 Copy Public Key to Kali

**From Windows PowerShell:**

```powershell
# Display your public key
cat "$env:USERPROFILE\.ssh\id_rsa.pub"

# Copy the entire output (highlighted)
```

**On Kali, in terminal:**

```bash
# Create .ssh directory if needed
mkdir -p ~/.ssh
chmod 700 ~/.ssh

# Paste your public key (substitute YOUR_PUBLIC_KEY)
echo "YOUR_PUBLIC_KEY" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys

# Verify
cat ~/.ssh/authorized_keys
```

### 2.3 Test SSH Connection

**From Windows (PowerShell):**

```powershell
# Test SSH to Kali
ssh kali@192.168.56.20 "whoami"
```

Expected output: `kali`

**No password prompt = SSH key auth working! ✓**

---

## Part 3: Alternative - Password SSH (Simpler)

If you prefer password authentication (less secure but simpler):

### 3.1 Modify Kali SSH Server Config

In Kali terminal:

```bash
# Backup original config
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak

# Edit SSH config
sudo nano /etc/ssh/sshd_config
```

Find and modify these lines:
```
PasswordAuthentication yes
PubkeyAuthentication yes
```

Save (Ctrl+X, then Y, then Enter).

### 3.2 Restart SSH

```bash
sudo systemctl restart ssh
```

### 3.3 Test Password Auth

**From Windows PowerShell:**

```powershell
# Test (will prompt for password)
ssh kali@192.168.56.20 "whoami"

# Enter password: kali (default)
```

---

## Part 4: Update run_attack.sh for Your Setup

### 4.1 Modify Script for SSH Configuration

Edit `scripts/run_attack.sh` and update these lines:

```bash
KALI_VM="Kali"
RC_FILE_HOST="msf/ms17_010.rc"
RC_FILE_KALI="/root/ms17_010.rc"     # Change to /home/kali/ms17_010.rc if not root
TARGET_IP="192.168.56.10"
ATTACKER_IP="192.168.56.20"
SSH_USER="kali"
# SSH_PASS="kali"  # Only if using password auth (leave empty for key auth)
TIMEOUT=300
```

### 4.2 For Password Authentication (WSL/Git Bash only)

If using password auth, install `sshpass`:

**On Windows (Git Bash or WSL):**

```bash
# WSL
sudo apt install -y sshpass

# Git Bash (via Chocolatey)
choco install sshpass
```

Then modify the SCP and SSH commands:

```bash
# Instead of:
scp -o StrictHostKeyChecking=no ...

# Use:
sshpass -p "kali" scp -o StrictHostKeyChecking=no ...

# And for SSH:
sshpass -p "kali" ssh -o StrictHostKeyChecking=no ...
```

---

## Part 5: Test run_attack.sh

### 5.1 Navigate to Project Directory

**Windows PowerShell:**

```powershell
cd "D:\Semestre 2\stage\mini-labkeeper"
```

### 5.2 Run Script Manually (Test)

**Option A: WSL/Git Bash**

```bash
bash scripts/run_attack.sh
```

**Option B: PowerShell**

```powershell
bash scripts/run_attack.sh -file "msf/ms17_010.rc"
```

### 5.3 Expected Output

```
========================================
MS17-010 EternalBlue Automated Attack
========================================
[*] Start time: Wed Mar 26 12:00:00 2026
[*] Target: 192.168.56.10
[*] Attacker: 192.168.56.20
[*] RC Script: msf/ms17_010.rc

[+] Fichier RC trouvé
[+] Kali est en cours d'exécution
[*] Vérification de Kali...
[*] Transfert du fichier RC vers Kali...
[+] Fichier RC transféré avec succès

[*] Lancement de Metasploit sur Kali...
[*] Commande: msfconsole -q -r /root/ms17_010.rc

[*] Metasploit loading...
[+] Started reverse TCP handler on 192.168.56.20:4444
[+] Payload was successfully delivered!
[*] Meterpreter session 1 opened
...
[+] SUCCÈS: Exploitation terminée ✓
```

---

## Part 6: Integration with Flask

### 6.1 Update Flask Route

In `app.py`, locate the `/lab/attack` route:

```python
@app.route('/lab/attack', methods=['POST'])
def attack():
    try:
        # Run the attack script
        result = subprocess.run(
            ['bash', 'scripts/run_attack.sh'],
            capture_output=True,
            text=True,
            timeout=300  # 5 minutes
        )
        
        log_output = result.stdout + "\n" + result.stderr
        
        # Save to Flask log
        app.logger.info(f"Attack executed: {result.returncode}")
        app.logger.info(log_output)
        
        # Return status
        return jsonify({
            'status': 'success' if result.returncode == 0 else 'failed',
            'output': log_output,
            'returncode': result.returncode
        }), 200 if result.returncode == 0 else 500
        
    except subprocess.TimeoutExpired:
        app.logger.error("Attack timed out")
        return jsonify({'status': 'timeout', 'error': 'Attack execution timed out'}), 504
    except Exception as e:
        app.logger.error(f"Attack failed: {str(e)}")
        return jsonify({'status': 'error', 'error': str(e)}), 500
```

### 6.2 Test Flask Route

```bash
# Start Flask app
python app.py

# In another terminal, trigger the attack
curl -X POST http://localhost:5000/lab/attack

# Or via browser dashboard button
```

---

## Troubleshooting

### SSH Connection Refused

```
ssh: connect to host 192.168.56.20 port 22: Connection refused
```

**Solution:**
1. Verify Kali VM is running
2. Verify Kali IP: `ip addr show eth1` in Kali
3. Check SSH status: `sudo systemctl status ssh`
4. Restart SSH: `sudo systemctl restart ssh`

### SSH Key Permission Denied

```
Permission denied (publickey).
```

**Solution:**
```bash
# In Kali (fix authorized_keys permissions)
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

### SCP File Transfer Fails

```
scp: not found
```

**Solution:**
```bash
# On Windows, ensure openssh is installed
# PowerShell 7+: has openssh built-in
# Or use WSL: sudo apt install openssh-client
```

### Metasploit Cannot Find RC File

```
[*] resource (./ms17_010.rc)> Could not find module
```

**Solution:**
1. Verify RC file was transferred: `ls -la /root/ms17_010.rc` on Kali
2. Check RC file syntax: `cat /root/ms17_010.rc`
3. Verify Metasploit is installed: `msfconsole --version`

### Network Connectivity Issues

```bash
# From Windows, ping Kali
ping 192.168.56.20

# From Kali, ping Windows10
ping 192.168.56.10

# Verify Host-Only network
VBoxManage list hostonlyifs
```

---

## Quick Reference

### SSH Key Auth (Recommended)

```bash
# Windows - Generate key
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""

#  Kali - Add public key
echo "$(cat ~/.ssh/id_rsa.pub)" >> ~/.ssh/authorized_keys

# Test
ssh kali@192.168.56.20 "whoami"
# Output: kali ✓
```

### Verify SSH is Working

```bash
# List running SSH service
sudo systemctl status ssh

# Check SSH port listening
sudo ss -tulpn | grep sshd

# Connect test
ssh -v kali@192.168.56.20 exit
```

### Run Attack Script

```bash
# Direct execution
bash scripts/run_attack.sh

# With output logging
bash scripts/run_attack.sh | tee logs/manual_test.txt

# Docker/Container (if applicable)
docker exec <container> bash scripts/run_attack.sh
```

---

## Security Notes

⚠️ **Important for Production:**

1. **Don't use default passwords** - Change Kali password after setup
2. **Disable password auth if key auth works** - Only use `PasswordAuthentication yes` for testing
3. **Use firewall rules** - Block port 22 except from trusted IPs
4. **Rotate SSH keys periodically** - 90-180 day rotations recommended
5. **Use key passphrases** - Protect your private key with a passphrase

---

## Next Steps

1. ✅ Enable SSH on Kali
2. ✅ Configure key authentication OR password authentication
3. ✅ Test SSH connection from Windows
4. ✅ Run `run_attack.sh` script manually
5. ✅ Integrate with Flask `/lab/attack` route
6. ✅ Test full attack from Flask dashboard

See [WEEK3_NETWORK_EXPLOITATION.md](WEEK3_NETWORK_EXPLOITATION.md) for exploitation details.
