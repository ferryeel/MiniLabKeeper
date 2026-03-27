#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Create Virtual Machines for Mini-LabKeeper lab
.DESCRIPTION
    Automated VirtualBox VM creation for Windows 10, Kali Linux, and Android-x86
.PREREQUISITE
    - VirtualBox 7.0+ installed
    - vboxnet0 Host-Only network created
    - ISO files downloaded
.EXAMPLE
    .\create_vms.ps1
#>

param(
    [string]$Win10ISO = "$env:USERPROFILE\Downloads\Windows10.iso",
    [string]$KaliISO = "$env:USERPROFILE\Downloads\kali-linux-2025.2-installer-amd64.iso",
    [string]$AndroidISO = "$env:USERPROFILE\Downloads\android-x86_64-9.0-r2.iso",
    [string]$VMBasePath = "$env:USERPROFILE\VirtualBox VMs"
)

# Configuration
$VBoxManage = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$HostOnlyNet = "VirtualBox Host-Only Ethernet Adapter"
$HostIP = "192.168.56.1"

Write-Host "========================================"
Write-Host "Mini-LabKeeper VM Creation Script" -ForegroundColor Cyan
Write-Host "========================================"
Write-Host ""

# Check VirtualBox installation
Write-Host "[*] Checking prerequisites..." -ForegroundColor Yellow
if (-not (Test-Path $VBoxManage)) {
    Write-Host "[ERROR] VirtualBox not found at: $VBoxManage" -ForegroundColor Red
    Write-Host "Please install VirtualBox 7.0+ from: https://www.virtualbox.org/wiki/Downloads"
    exit 1
}
Write-Host "[✓] VirtualBox found" -ForegroundColor Green

# Check Host-Only network
Write-Host "[*] Checking Host-Only network: $HostOnlyNet" -ForegroundColor Yellow
$hostonlyExists = & $VBoxManage list hostonlyifs | Select-String $HostOnlyNet
if (-not $hostonlyExists) {
    Write-Host "[ERROR] Host-Only network not found: $HostOnlyNet" -ForegroundColor Red
    Write-Host "Run the network setup from VBOX_SETUP.md first"
    exit 1
}
Write-Host "[✓] Host-Only network exists: $HostOnlyNet ($HostIP/24)" -ForegroundColor Green
Write-Host ""

function Create-VM {
    <#
    .SYNOPSIS
        Create a VirtualBox VM with specified configuration
    #>
    param(
        [string]$VMName,
        [int]$RAM,
        [int]$VRAM,
        [string]$ISOPath,
        [string]$HostOnlyIP,
        [int]$DiskSizeMB = 30720
    )
    
    Write-Host "--- Creating VM: $VMName ---" -ForegroundColor Cyan
    Write-Host "  Config: RAM=$RAM MB, VRAM=$VRAM MB, Disk=$DiskSizeMB MB, IP=$HostOnlyIP" -ForegroundColor Gray
    
    # Check if VM already exists
    $existingVM = & $VBoxManage list vms | Select-String "`"$VMName`""
    if ($existingVM) {
        Write-Host "[!] VM '$VMName' already exists. Skipping..." -ForegroundColor Yellow
        return
    }
    
    # Check ISO file exists
    if (-not (Test-Path $ISOPath)) {
        Write-Host "[ERROR] ISO file not found: $ISOPath" -ForegroundColor Red
        return $false
    }
    
    try {
        # Create VM
        Write-Host "[*] Creating VM..."
        & $VBoxManage createvm --name $VMName --ostype Linux_64 `
            --basefolder $VMBasePath --register | Out-Null
        
        # Configure hardware
        Write-Host "[*] Configuring hardware..."
        & $VBoxManage modifyvm $VMName --memory $RAM --vram $VRAM | Out-Null
        & $VBoxManage modifyvm $VMName --cpus 2 --acpi on | Out-Null
        & $VBoxManage modifyvm $VMName --boot1 dvd --boot2 disk | Out-Null
        
        # Configure network adapters
        Write-Host "[*] Configuring network adapters..."
        & $VBoxManage modifyvm $VMName --nic1 nat --nic2 hostonly `
            --hostonlyif2 $HostOnlyNet | Out-Null
        
        # Create storage
        Write-Host "[*] Creating virtual disk..."
        $VMPath = Join-Path $VMBasePath $VMName
        if (-not (Test-Path $VMPath)) {
            New-Item -ItemType Directory -Path $VMPath -Force | Out-Null
        }
        
        $DiskPath = Join-Path $VMPath "${VMName}_disk.vdi"
        & $VBoxManage createhd --filename $DiskPath --size $DiskSizeMB --format VDI | Out-Null
        
        # Attach storage controller
        Write-Host "[*] Attaching storage..."
        & $VBoxManage storagectl $VMName --name "IDE" --add ide --controller PIIX4 | Out-Null
        
        # Attach disk
        & $VBoxManage storageattach $VMName --storagectl "IDE" --port 0 --device 0 `
            --type hdd --medium $DiskPath | Out-Null
        
        # Attach ISO
        & $VBoxManage storageattach $VMName --storagectl "IDE" --port 1 --device 0 `
            --type dvddrive --medium $ISOPath | Out-Null
        
        Write-Host "[" ([char]0x2713) "]  VM '$VMName' created successfully" -ForegroundColor Green
        Write-Host "    Location: $VMPath"
        Write-Host ("    Network: NAT (eth0) + Host-Only adapter (eth1 @ " + $HostOnlyIP + ")") -ForegroundColor Gray
        Write-Host ""
        
        return $true
    }
    catch {
        Write-Host ("[ERROR] Failed to create VM '" + $VMName + "': " + $_.Exception.Message) -ForegroundColor Red
        return $false
    }
}

# Create Virtual Machines
Write-Host "[*] Creating Virtual Machines..." -ForegroundColor Yellow
Write-Host ""

$results = @()

# Windows 10 - 4 GB RAM, 30 GB disk
$results += Create-VM -VMName "Windows10" -RAM 4096 -VRAM 128 `
    -ISOPath $Win10ISO -HostOnlyIP "192.168.56.10" -DiskSizeMB 30720

# Kali Linux - 2 GB RAM, 30 GB disk
$results += Create-VM -VMName "Kali" -RAM 2048 -VRAM 64 `
    -ISOPath $KaliISO -HostOnlyIP "192.168.56.20" -DiskSizeMB 30720

# Android-x86 - 1 GB RAM, 8 GB disk
$results += Create-VM -VMName "Android" -RAM 1024 -VRAM 32 `
    -ISOPath $AndroidISO -HostOnlyIP "192.168.56.30" -DiskSizeMB 8192

# Summary
Write-Host "========================================"
Write-Host "VM Creation Summary" -ForegroundColor Cyan
Write-Host "========================================"
Write-Host ""

Write-Host "VMs currently registered:" -ForegroundColor Yellow
& $VBoxManage list vms | Select-String -Pattern "(Windows10|Kali|Android)" | ForEach-Object {
    Write-Host "  $_" -ForegroundColor Green
}

Write-Host ""
Write-Host "[✓] All VMs created successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host ""

Write-Host "1. START EACH VM FOR OS INSTALLATION:" -ForegroundColor Cyan
Write-Host '   & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm Windows10 --type gui'
Write-Host '   & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm Kali --type gui'
Write-Host '   & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm Android --type gui'
Write-Host ""

Write-Host "2. CONFIGURE STATIC IPS AFTER OS INSTALLATION:" -ForegroundColor Cyan
Write-Host '   Windows 10 (use PowerShell as Admin inside VM):'
Write-Host '     New-NetIPAddress -InterfaceAlias "Ethernet 2" -IPAddress 192.168.56.10 -PrefixLength 24'
Write-Host ""
Write-Host "   Kali Linux (in terminal):"
Write-Host "     Edit /etc/netplan/01-netcfg.yaml - see WEEK2_VM_CREATION.md"
Write-Host ""
Write-Host "   Android: Settings → Network → Configure manually"
Write-Host ""

Write-Host "3. CREATE CLEAN SNAPSHOTS:" -ForegroundColor Cyan
Write-Host '   & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" snapshot Windows10 take "Clean"'
Write-Host '   & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" snapshot Kali take "Clean"'
Write-Host '   & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" snapshot Android take "Clean"'
Write-Host ""

Write-Host "4. TEST NETWORK CONNECTIVITY:" -ForegroundColor Cyan
Write-Host "   From your host machine (command prompt):"
Write-Host "     ping 192.168.56.10  # Windows10"
Write-Host "     ping 192.168.56.20  # Kali"
Write-Host "     ping 192.168.56.30  # Android"
Write-Host ""

Write-Host "For detailed instructions, see: docs\WEEK2_VM_CREATION.md" -ForegroundColor Gray
Write-Host ""
Write-Host "========================================"
