# VirtualBox Installation & Configuration Guide

## Week 1: Foundation Setup

### Prerequisites
- Windows 10/11 or Linux host
- At least 12 GB available RAM (4 GB minimum)
- 50+ GB free disk space for VMs
- Administrator/sudo access

### Step 1: Download & Install VirtualBox 7

#### Windows
1. Go to [VirtualBox Downloads](https://www.virtualbox.org/wiki/Downloads)
2. Download **VirtualBox 7.0+ for Windows**
3. Run the installer: `VirtualBox-7.0.x-Win.exe`
4. Accept default settings, proceed through wizard
5. When prompted, allow network driver installation
6. **Reboot** when installation completes

#### Linux (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install virtualbox-7.0
```

#### macOS
```bash
# Using Homebrew
brew install virtualbox
```

### Step 2: Install VirtualBox Extension Pack

The Extension Pack provides:
- USB 3.0 support
- Remote Desktop Protocol (RDP)
- VirtualBox disk encryption

**Download & Install**:
1. Download **VirtualBox 7.0 Extension Pack** from VirtualBox website
2. Double-click the `.extpack` file
3. VirtualBox opens and prompts for installation
4. Click **Install** and accept the license

### Step 3: Verify VT-x (CPU Virtualization)

Virtualization must be enabled in BIOS for better performance.

#### Windows
Open PowerShell as Administrator:
```powershell
Get-WmiObject -Namespace "root\cimv2" -Class Win32_Processor | Format-List Characteristics
# Look for value containing virtualization (bit 5 = VT-x enabled)
```

Or use systeminfo:
```powershell
systeminfo | find "Hyper-V"
```

#### Linux
```bash
grep -o 'vmx\|svm' /proc/cpuinfo
# vmx = Intel VT-x, svm = AMD-V
```

If not present, reboot into BIOS and enable:
- Intel: **VT-x** or **Virtualization Technology**
- AMD: **SVM** or **Secure Virtual Machine**

### Step 4: Create Host-Only Network (vboxnet0)

This isolates VMs from your host network.

#### Windows (PowerShell as Admin)
```powershell
# Create Host-Only adapter
VBoxManage hostonlyif create

# Configure IP
VBoxManage hostonlyif ipconfig vboxnet0 --ip 192.168.56.1 --netmask 255.255.255.0

# Verify
VBoxManage list hostonlyifs
```

#### Linux/macOS (Terminal)
```bash
sudo VBoxManage hostonlyif create
sudo VBoxManage hostonlyif ipconfig vboxnet0 --ip 192.168.56.1 --netmask 255.255.255.0
VBoxManage list hostonlyifs
```

**Expected Output**:
```
Name:            vboxnet0
GUID:            786f6276-656e-4074-8000-0a0027000000
DHCP:            Disabled
IPAddress:       192.168.56.1
NetworkMask:     255.255.255.0
```

### Step 5: Download Required ISO Files

Create a directory for ISOs:
```bash
mkdir ~/iso
cd ~/iso
```

Download the following (total ~15 GB):

1. **Windows 10 Evaluation Edition**
   - [Microsoft Evaluation Center](https://www.microsoft.com/en-us/evalcenter/evaluate-windows-10-enterprise)
   - File: `Windows10.iso` (~5.2 GB)
   - Password-protected: Use a VM for 180 days

2. **Kali Linux 2025.2**
   - [Kali Downloads](https://www.kali.org/get-kali/)
   - File: `kali-linux-2025.2-installer-amd64.iso` (~4.1 GB)
   - Select the **Installer** version (not live)

3. **Android-x86 9.0 r2**
   - [Android-x86 SourceForge](https://sourceforge.net/projects/android-x86/files/)
   - File: `android-x86_64-9.0-r2.iso` (~648 MB)

### Step 6: Test Your Setup

Create a test VM to verify everything works:

```bash
cd ~/VirtualBox\ VMs

# Create test VM
VBoxManage createvm --name TestVM --ostype Linux_64 --register

# Start it (empty, should exit immediately)
VBoxManage startvm TestVM --type headless

# Clean up
VBoxManage unregistervm TestVM --delete
```

### ✅ Completion Checklist for Week 1

- [ ] VirtualBox 7 installed and working
- [ ] Extension Pack installed
- [ ] VT-x/SVM verified enabled in BIOS
- [ ] Host-Only network created (`vboxnet0`)
- [ ] Network configured: `192.168.56.1/24`
- [ ] All 3 ISO files downloaded
- [ ] Test VM creation successful
- [ ] Screenshots documented in README
- [ ] Initial commit: "Week 1 - VirtualBox setup complete"

### Troubleshooting

**"VT-x not available"**
- Reboot into BIOS and enable virtualization
- Check motherboard supports VT-x (most modern CPUs do)

**"Host-Only adapter won't create"**
```bash
# On Windows, try with full Administrator:
cmd /c "VBoxManage hostonlyif create"

# On Linux, you may need sudo:
sudo VBoxManage hostonlyif create
```

**"Cannot access VirtualBox GUI"**
- Ensure you have appropriate permissions
- On Linux: Add user to `vboxusers` group: `sudo usermod -aG vboxusers $USER`

**"Network not working"**
- Verify vboxnet0 IP: `VBoxManage list hostonlyifs`
- Check firewall isn't blocking Host-Only adapter

---

**Next**: Week 2 - VM Creation with Network Configuration
