# VM Creation Guide - Week 2

This guide provides step-by-step instructions for creating the three virtual machines used in the Mini-LabKeeper lab.

## Prerequisites

✅ Completed Week 1:
- VirtualBox 7 installed & Extension Pack installed
- Host-Only network `vboxnet0` created (192.168.56.1/24)
- All ISO files downloaded
- VT-x/SVM enabled in BIOS

## VM Configuration Summary

| VM | OS | RAM | VRAM | IP Address | Role |
|----|----|----|------|------------|------|
| **Windows10** | Windows 10 Eval | 4 GB | 128 MB | 192.168.56.10 | Target (vulnerable) |
| **Kali** | Kali Linux 2025.2 | 2 GB | 64 MB | 192.168.56.20 | Attacker (Metasploit) |
| **Android** | Android-x86 9 | 1 GB | 32 MB | 192.168.56.30 | Network monitor |

## VM 1: Windows 10 (Target Machine)

### Create VM
1. Open VirtualBox GUI
2. Click **Machine** → **New**
3. Fill in:
   - **Name**: `Windows10`
   - **Type**: `Microsoft Windows`
   - **Version**: `Windows 10 (64-bit)`
   - **Memory**: `4096 MB`
   - **Create a virtual hard disk now**: ✓ (40 GB VDI)

### Install OS
1. Right-click `Windows10` → **Settings** → **Storage**
2. **IDE Controller** → Click CD button → Select `Windows10.iso`
3. Click **OK**
4. Start VM
5. Press any key to boot from ISO
6. Follow Windows 10 installation:
   - Choose **Custom Install**
   - Select the virtual disk, continue with defaults
   - After install, **disable** Windows Defender real-time scanning (for lab compatibility)

### Configure Network

#### Adapter 1: NAT (Internet Access)
1. **Machine** → **Settings** → **Network**
2. **Adapter 1**:
   - ✓ Enable Network Adapter
   - Attached to: **NAT**
   - Leave other settings default

#### Adapter 2: Host-Only (Lab Network)
1. **Adapter 2**:
   - ✓ Enable Network Adapter
   - Attached to: **Host-only Adapter**
   - Name: `vboxnet0`
   - Click **OK**

### Set Static IP (Host-Only)
1. Boot Windows10 VM
2. Open **Settings** → **Network & Internet** → **Change Adapter Options**
3. Right-click **Ethernet** (Adapter 2) → **Properties**
4. Select **Internet Protocol Version 4 (TCP/IPv4)** → **Properties**
5. Manually set:
   - IP: `192.168.56.10`
   - Netmask: `255.255.255.0`
   - Gateway: `192.168.56.1`
   - DNS: `8.8.8.8`
6. Click **OK** → Close

### Verify Network
Open **Command Prompt** and run:
```cmd
ping 192.168.56.1      # Should get reply from host
ipconfig              # Verify IP is 192.168.56.10
```

### Create Snapshot
1. Right-click `Windows10` → **Snapshots**
2. Click **Take Snapshot**
3. Name: `Clean` (before exploitation)
4. Description: `Fresh Windows10 install - baseline`
5. Click **OK**

---

## VM 2: Kali Linux (Attacker Machine)

### Create VM
1. **Machine** → **New**
2. Fill in:
   - **Name**: `Kali`
   - **Type**: `Linux`
   - **Version**: `Linux 2.6 / 3.x / 4.x (64-bit)`
   - **Memory**: `2048 MB`
   - **Create virtual hard disk**: ✓ (30 GB VDI)

### Install OS
1. Settings → **Storage** → **IDE Controller** → Attach `kali-linux-2025.2-installer-amd64.iso`
2. Start VM
3. Boot from ISO (Graphical Install)
4. Follow installation:
   - Language: English
   - Hostname: `kali-lab`
   - Domain: leave blank
   - Root password: `kali` (for lab simplicity)
   - Disk partitioning: Guided (entire disk)
   - Continue with defaults
   - When prompted for **GRUB**, verify it installs to `/dev/sda`
5. Reboot after installation completes

### Configure Network

#### Adapter 1: NAT
1. Settings → **Network** → **Adapter 1**:
   - ✓ Enable
   - Attached to: **NAT**

#### Adapter 2: Host-Only
1. **Adapter 2**:
   - ✓ Enable
   - Attached to: **Host-only Adapter** (`vboxnet0`)

### Set Static IP (Host-Only)
Boot Kali and set static IP:

```bash
# Check current network interfaces
ip link

# Edit network configuration (usually ens9 or enp0s9)
sudo nmcli con mod "Wired connection 1" ipv4.addresses 192.168.56.20/24 ipv4.method manual
sudo nmcli con up "Wired connection 1"

# Verify
ip addr show
ping 192.168.56.1
```

### Install Metasploit
```bash
sudo apt update
sudo apt install -y metasploitframework

# Verify installation
msfconsole -v
```

### Create Snapshot
1. Right-click `Kali` → **Snapshots** → **Take Snapshot**
2. Name: `Clean`
3. Description: `Fresh Kali install with Metasploit installed`

---

## VM 3: Android-x86 (Optional Network Component)

### Create VM
1. **Machine** → **New**
2. Fill in:
   - **Name**: `Android`
   - **Type**: `Linux`
   - **Version**: `Linux 2.6 / 3.x / 4.x (64-bit)`
   - **Memory**: `1024 MB`
   - **Create virtual hard disk**: ✓ (8 GB VDI)

### Install OS
1. Settings → **Storage** → Attach `android-x86_64-9.0-r2.iso`
2. Start VM
3. When prompt appears, select **Run Android-x86 in...** → **Installation...**
4. Select virtual disk and continue
5. When installation completes, reboot

### Configure Network (Same as above)
- Adapter 1: NAT
- Adapter 2: Host-Only vboxnet0
- IP: `192.168.56.30`

### Create Snapshot
1. Snapshots → **Take Snapshot**
2. Name: `Clean`

---

## Test Network Connectivity

From your **Host** machine, verify all VMs:

### Windows (PowerShell)
```powershell
ping 192.168.56.10  # Windows10
ping 192.168.56.20  # Kali
ping 192.168.56.30  # Android
```

### Linux/macOS (Terminal)
```bash
ping -c 1 192.168.56.10
ping -c 1 192.168.56.20
ping -c 1 192.168.56.30
```

**Expected**: All 3 pings should succeed with 0% packet loss.

---

## Week 2 Completion Checklist

- [ ] **Windows10 VM Created**
  - [ ] 4 GB RAM, 40 GB disk
  - [ ] Both adapters (NAT + Host-Only) configured
  - [ ] Static IP: 192.168.56.10
  - [ ] "Clean" snapshot created
  - [ ] Can ping 192.168.56.1 from VM

- [ ] **Kali VM Created**
  - [ ] 2 GB RAM, 30 GB disk
  - [ ] Both adapters configured
  - [ ] Static IP: 192.168.56.20
  - [ ] Metasploit installed & working
  - [ ] "Clean" snapshot created
  - [ ] Can ping 192.168.56.1 from VM

- [ ] **Android VM Created** (optional)
  - [ ] 1 GB RAM, 8 GB disk
  - [ ] Both adapters configured
  - [ ] Static IP: 192.168.56.30
  - [ ] "Clean" snapshot created

- [ ] **Network Testing**
  - [ ] All 3 VMs respond to ping from host
  - [ ] All VMs can ping host (192.168.56.1)
  - [ ] VMs can access internet via NAT adapter

- [ ] **Documentation**
  - [ ] Screenshots of each VM's network config
  - [ ] Network test results in journal.md
  - [ ] Git commit: "Week 2 - All VMs created with proper networking"

---

## Troubleshooting

### "VM won't boot from ISO"
- Check Storage settings - ISO must be attached to CD/DVD drive
- Try mounting as **IDE** controller

### "No network connection"
- Verify Host-Only adapter is enabled: `VBoxManage list hostonlyifs`
- In VM, check network interfaces: `ip link` (Linux) or `ipconfig` (Windows)
- Reset network settings in VM

### "Static IP not persisting"
- On Windows: Use "Set as Default" in network settings
- On Linux: Verify NetworkManager is restarting the connection correctly

### "Metasploit not found on Kali"
```bash
sudo apt install -y metasploitframework
# Wait a few minutes for installation
```

---

**Next**: Week 3 - Network Discovery & Manual Exploitation
