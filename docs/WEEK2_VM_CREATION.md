# Week 2: VM Creation & Network Configuration

## Objectives

- Create 3 isolated virtual machines with proper specifications
- Configure dual network adapters (NAT + Host-Only)
- Set static IP addresses on Host-Only network
- Create clean snapshots for reproducibility
- Validate network connectivity between VMs

## VM Specifications

| VM | OS | RAM | vRAM | Disk | Host-Only IP | NAT |
|----|----|-----|------|------|--------------|-----|
| **Windows10** | Windows 10 Eval | 4 GB | 128 MB | 30 GB | 192.168.56.10 | Yes |
| **Kali** | Kali Linux 2025.2 | 2 GB | 64 MB | 30 GB | 192.168.56.20 | Yes |
| **Android** | Android-x86 9.0 r2 | 1 GB | 32 MB | 8 GB | 192.168.56.30 | Yes |

## Prerequisites

- ✅ VirtualBox 7.0+ installed
- ✅ Extension Pack installed
- ✅ vboxnet0 Host-Only network created (192.168.56.0/24)
- ✅ ISO files downloaded (see [VBOX_SETUP.md](VBOX_SETUP.md) Step 5)

## Option 1: Automated Creation (Windows PowerShell)

### Setup ISO Paths

Create a `vm_config.ps1` file in your workspace with ISO paths:

```powershell
# vm_config.ps1
$ISOPaths = @{
    "Windows10" = "D:\Semestre 2\stage\ISO\Windows.iso"
    "Kali"      = "D:\Semestre 2\stage\ISO\kali-linux-2026.1-installer-amd64.iso"
    "Android"   = "D:\Semestre 2\stage\ISO\android-x86_64-9.0-r2.iso"
}

$VMPath = "$env:USERPROFILE\VirtualBox VMs"
$VBoxManage = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$HostOnlyNet = "VirtualBox Host-Only Ethernet Adapter"
$HostIP = "192.168.56.1"
```

### Run VM Creation (PowerShell)

```powershell
# Import configuration
. ./vm_config.ps1

function Create-VM {
    param(
        [string]$VMName,
        [int]$RAM,
        [int]$VRAM,
        [string]$ISOPath,
        [string]$IP,
        [int]$DiskSize = 30720  # MB
    )
    
    Write-Host "=== Creating VM: $VMName ===" -ForegroundColor Cyan
    
    # Check if VM exists
    $existingVM = & $VBoxManage list vms | Select-String "\"$VMName\""
    if ($existingVM) {
        Write-Host "VM '$VMName' already exists. Skipping..." -ForegroundColor Yellow
        return
    }
    
    # Check ISO exists
    if (-not (Test-Path $ISOPath)) {
        Write-Host "ERROR: ISO not found: $ISOPath" -ForegroundColor Red
        return
    }
    
    Write-Host "[*] Creating VM: $VMName (RAM: ${RAM}MB, VRAM: ${VRAM}MB)" -ForegroundColor Green
    
    # Create VM
    & $VBoxManage createvm --name $VMName --ostype Linux_64 --basefolder "$VMPath" --register
    
    # Configure hardware
    & $VBoxManage modifyvm $VMName --memory $RAM --vram $VRAM
    & $VBoxManage modifyvm $VMName --cpus 2 --acpi on
    & $VBoxManage modifyvm $VMName --boot1 dvd --boot2 disk
    
    # Network adapters
    & $VBoxManage modifyvm $VMName --nic1 nat --nic2 hostonly --hostonlyif2 $HostOnlyNet
    
    # Storage
    $DiskPath = "$VMPath\$VMName\${VMName}_disk.vdi"
    New-Item -ItemType Directory -Path "$VMPath\$VMName" -Force | Out-Null
    
    & $VBoxManage createhd --filename $DiskPath --size $DiskSize --format VDI
    
    # Attach storage controller
    & $VBoxManage storagectl $VMName --name "IDE" --add ide --controller PIIX4
    
    # Attach disk
    & $VBoxManage storageattach $VMName --storagectl "IDE" --port 0 --device 0 `
        --type hdd --medium $DiskPath
    
    # Attach ISO to secondary IDE port
    & $VBoxManage storageattach $VMName --storagectl "IDE" --port 1 --device 0 `
        --type dvddrive --medium $ISOPath
    
    Write-Host "[✓] VM '$VMName' created successfully" -ForegroundColor Green
    Write-Host "    Network adapters: NAT (eth0) + Host-Only (eth1) on $HostOnlyNet"
    Write-Host "    Disk: $DiskPath"
}

# Create all VMs
Create-VM -VMName "Windows10" -RAM 4096 -VRAM 128 -ISOPath $ISOPaths["Windows10"] -IP "192.168.56.10" -DiskSize 30720
Create-VM -VMName "Kali" -RAM 2048 -VRAM 64 -ISOPath $ISOPaths["Kali"] -IP "192.168.56.20" -DiskSize 30720
Create-VM -VMName "Android" -RAM 1024 -VRAM 32 -ISOPath $ISOPaths["Android"] -IP "192.168.56.30" -DiskSize 8192

Write-Host "`n[✓] All VMs created successfully!" -ForegroundColor Green
```

## Option 2: Manual Creation (Step-by-Step)

### Step 1: Create Windows 10 VM

```powershell
$VBoxManage = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$Win10ISO = "C:\path\to\Windows10.iso"  # Update this path

# Create VM
& $VBoxManage createvm --name Windows10 --ostype Windows10_64 `
    --basefolder "$env:USERPROFILE\VirtualBox VMs" --register

# Configure hardware
& $VBoxManage modifyvm Windows10 --memory 4096 --vram 128
& $VBoxManage modifyvm Windows10 --cpus 2 --acpi on --boot1 dvd --boot2 disk

# Network adapters (NAT + Host-Only)
& $VBoxManage modifyvm Windows10 --nic1 nat --nic2 hostonly --hostonlyif2 vboxnet0

# Storage
$DiskPath = "$env:USERPROFILE\VirtualBox VMs\Windows10\Windows10_disk.vdi"
New-Item -ItemType Directory -Path "$env:USERPROFILE\VirtualBox VMs\Windows10" -Force | Out-Null

& $VBoxManage createhd --filename $DiskPath --size 30720 --format VDI

& $VBoxManage storagectl Windows10 --name "IDE" --add ide --controller PIIX4

# Attach disk
& $VBoxManage storageattach Windows10 --storagectl "IDE" --port 0 --device 0 `
    --type hdd --medium $DiskPath

# Attach ISO
& $VBoxManage storageattach Windows10 --storagectl "IDE" --port 1 --device 0 `
    --type dvddrive --medium $Win10ISO
```

### Step 2: Create Kali Linux VM

```powershell
$KaliISO = "C:\path\to\kali-linux-2025.2-installer-amd64.iso"  # Update this path

# Create VM
& $VBoxManage createvm --name Kali --ostype Linux_64 `
    --basefolder "$env:USERPROFILE\VirtualBox VMs" --register

# Configure hardware
& $VBoxManage modifyvm Kali --memory 2048 --vram 64
& $VBoxManage modifyvm Kali --cpus 2 --acpi on --boot1 dvd --boot2 disk

# Network adapters
& $VBoxManage modifyvm Kali --nic1 nat --nic2 hostonly --hostonlyif2 vboxnet0

# Storage
$DiskPath = "$env:USERPROFILE\VirtualBox VMs\Kali\Kali_disk.vdi"
New-Item -ItemType Directory -Path "$env:USERPROFILE\VirtualBox VMs\Kali" -Force | Out-Null

& $VBoxManage createhd --filename $DiskPath --size 30720 --format VDI

& $VBoxManage storagectl Kali --name "IDE" --add ide --controller PIIX4
& $VBoxManage storageattach Kali --storagectl "IDE" --port 0 --device 0 `
    --type hdd --medium $DiskPath
& $VBoxManage storageattach Kali --storagectl "IDE" --port 1 --device 0 `
    --type dvddrive --medium $KaliISO
```

### Step 3: Create Android-x86 VM

```powershell
$AndroidISO = "C:\path\to\android-x86_64-9.0-r2.iso"  # Update this path

# Create VM
& $VBoxManage createvm --name Android --ostype Linux_64 `
    --basefolder "$env:USERPROFILE\VirtualBox VMs" --register

# Configure hardware (minimal resources)
& $VBoxManage modifyvm Android --memory 1024 --vram 32
& $VBoxManage modifyvm Android --cpus 2 --acpi on --boot1 dvd --boot2 disk

# Network adapters
& $VBoxManage modifyvm Android --nic1 nat --nic2 hostonly --hostonlyif2 vboxnet0

# Storage
$DiskPath = "$env:USERPROFILE\VirtualBox VMs\Android\Android_disk.vdi"
New-Item -ItemType Directory -Path "$env:USERPROFILE\VirtualBox VMs\Android" -Force | Out-Null

& $VBoxManage createhd --filename $DiskPath --size 8192 --format VDI

& $VBoxManage storagectl Android --name "IDE" --add ide --controller PIIX4
& $VBoxManage storageattach Android --storagectl "IDE" --port 0 --device 0 `
    --type hdd --medium $DiskPath
& $VBoxManage storageattach Android --storagectl "IDE" --port 1 --device 0 `
    --type dvddrive --medium $AndroidISO
```

## Step 4: Configure Static IPs (Inside Each VM)

### Windows 10

After installation completes, set static IP:

```powershell
# Run in Windows 10 (Admin PowerShell)
New-NetIPAddress -InterfaceAlias "Ethernet 2" -IPAddress 192.168.56.10 `
    -PrefixLength 24 -DefaultGateway 192.168.56.1

Set-DnsClientServerAddress -InterfaceAlias "Ethernet 2" `
    -ServerAddresses 8.8.8.8, 8.8.4.4
```

### Kali Linux

After installation, edit netplan:

```bash
# In Kali terminal
sudo nano /etc/netplan/01-netcfg.yaml
```

Add:
```yaml
network:
  version: 2
  ethernets:
    eth1:
      dhcp4: no
      addresses:
        - 192.168.56.20/24
      gateway4: 192.168.56.1
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]
```

Then apply:
```bash
sudo netplan apply
```

### Android-x86

Android may auto-configure, but you can set manually in Settings → Network.

## Step 5: Create Clean Snapshots

After each VM is fully installed and configured:

```powershell
& $VBoxManage snapshot Windows10 take "Clean" --description "Fresh Windows 10 installation"
& $VBoxManage snapshot Kali take "Clean" --description "Fresh Kali Linux installation"
& $VBoxManage snapshot Android take "Clean" --description "Fresh Android-x86 installation"

# Verify snapshots
& $VBoxManage snapshot Windows10 list
& $VBoxManage snapshot Kali list
& $VBoxManage snapshot Android list
```

## Step 6: Test Network Connectivity

### From Host (192.168.56.1)

```powershell
# Test ping
ping 192.168.56.10  # Windows10
ping 192.168.56.20  # Kali
ping 192.168.56.30  # Android
```

### Between VMs

From Windows 10:
```powershell
ping 192.168.56.20  # Kali
ping 192.168.56.30  # Android
```

From Kali:
```bash
ping 192.168.56.10  # Windows10
ping 192.168.56.30  # Android
```

## Verification Checklist

- [ ] All 3 VMs created in VirtualBox
- [ ] Each VM has 2 network adapters configured (NAT + Host-Only)
- [ ] Each VM boots from ISO
- [ ] Operating systems install successfully
- [ ] Static IPs configured on Host-Only adapter (eth1/Ethernet 2)
- [ ] Ping tests successful between all VMs and host
- [ ] "Clean" snapshots created for each VM
- [ ] VMs shut down cleanly

## Troubleshooting

### VM won't boot from ISO
- Ensure ISO path is correct
- Check IDE controller is set properly
- Verify ISO file isn't corrupted

### Network adapter not showing
- Restart the VM
- Check network settings in VirtualBox GUI
- Verify vboxnet0 exists: `VBoxManage list hostonlyifs`

### Can't ping between VMs
- Verify vboxnet0 is the same on both VMs
- Check Windows Firewall on Windows10 VM
- On Kali, verify interface has correct IP: `ip addr`

### VM slow to boot
- This is normal for first boot (especially Windows 10)
- First boot may take 10-15 minutes

## Next Steps

→ [Week 3: Metasploit Setup & Exploitation](WEEK3_METASPLOIT.md)

---

**Reference**: Offensive Security's "Building a Lab with Kali": https://www.offensive-security.com/kali-linux-lab-setup/
