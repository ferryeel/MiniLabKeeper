#!/bin/bash
# create_vms.sh - Automated VirtualBox VM creation script
# Creates Windows 10, Kali Linux, and Android-x86 virtual machines
# Prerequisites: VirtualBox 7.0+, ISO files downloaded

set -e

echo "========================================"
echo "Mini-LabKeeper VM Creation Script"
echo "========================================"

# Configuration
VBOX_MANAGE="VBoxManage"
VM_PATH="$HOME/VirtualBox VMs"
NETWORK_NAME="vboxnet0"
HOST_IP="192.168.56.1"
NETWORK_MASK="255.255.255.0"

# ISO file paths - UPDATE THESE WITH YOUR ISO LOCATIONS
WIN10_ISO="$HOME/Downloads/Windows10.iso"
KALI_ISO="$HOME/Downloads/kali-linux-2025.2-installer-amd64.iso"
ANDROID_ISO="$HOME/Downloads/android-x86_64-9.0-r2.iso"

echo "[*] Checking prerequisites..."

# Check if VirtualBox is installed
if ! command -v $VBOX_MANAGE &> /dev/null; then
    echo "[ERROR] VirtualBox is not installed. Please install VirtualBox 7.0+"
    exit 1
fi

echo "[✓] VirtualBox detected"

# Check if Host-Only network exists
echo "[*] Checking Host-Only network: $NETWORK_NAME"
if ! $VBOX_MANAGE list hostonlyifs | grep -q "$NETWORK_NAME"; then
    echo "[!] Creating Host-Only network: $NETWORK_NAME"
    $VBOX_MANAGE hostonlyif create
    $VBOX_MANAGE hostonlyif ipconfig "$NETWORK_NAME" --ip "$HOST_IP" --netmask "$NETWORK_MASK"
    echo "[✓] Host-Only network created: $NETWORK_NAME ($HOST_IP/$NETWORK_MASK)"
else
    echo "[✓] Host-Only network exists: $NETWORK_NAME"
fi

# Function to create a VM
create_vm() {
    local VM_NAME=$1
    local RAM=$2
    local VRAM=$3
    local ISO_FILE=$4
    local IP=$5
    
    echo ""
    echo "--- Creating VM: $VM_NAME ---"
    
    # Check if VM already exists
    if $VBOX_MANAGE list vms | grep -q "\"$VM_NAME\""; then
        echo "[!] VM '$VM_NAME' already exists. Skipping..."
        return
    fi
    
    # Check if ISO file exists
    if [ ! -f "$ISO_FILE" ]; then
        echo "[ERROR] ISO file not found: $ISO_FILE"
        echo "[!] Please download the ISO and update the path in create_vms.sh"
        return 1
    fi
    
    echo "[*] Creating VM: $VM_NAME (RAM: ${RAM}MB, VRAM: ${VRAM}MB)"
    
    # Create VM
    $VBOX_MANAGE createvm --name "$VM_NAME" --ostype Linux_64 \
        --basefolder "$VM_PATH" --register
    
    # Configure VM settings
    $VBOX_MANAGE modifyvm "$VM_NAME" --memory "$RAM" --vram "$VRAM"
    $VBOX_MANAGE modifyvm "$VM_NAME" --cpus 2 --acpi on --boot1 dvd --nic1 nat --nic2 hostonly --hostonlyif2 "$NETWORK_NAME"
    
    # Create virtual hard disk (disk size varies by VM)
    local DISK_SIZE=$6
    if [ -z "$DISK_SIZE" ]; then
        DISK_SIZE=30720  # Default to 30GB
    fi
    
    local DISK_PATH="$VM_PATH/$VM_NAME/${VM_NAME}_disk.vdi"
    mkdir -p "$(dirname "$DISK_PATH")"
    $VBOX_MANAGE createhd --filename "$DISK_PATH" --size "$DISK_SIZE" --format VDI
    
    # Attach storage controller
    $VBOX_MANAGE storagectl "$VM_NAME" --name "IDE" --add ide --controller PIIX4
    $VBOX_MANAGE storageattach "$VM_NAME" --storagectl "IDE" --port 0 --device 0 \
        --type hdd --medium "$DISK_PATH"
    
    # Attach ISO to secondary IDE port
    $VBOX_MANAGE storageattach "$VM_NAME" --storagectl "IDE" --port 1 --device 0 \
        --type dvddrive --medium "$ISO_FILE"
    
    # Set boot order (boot from DVD first, then HDD)
    $VBOX_MANAGE modifyvm "$VM_NAME" --boot1 dvd --boot2 disk
    
    echo "[✓] VM '$VM_NAME' created successfully"
    echo "    Hardware: ${RAM}MB RAM, ${VRAM}MB VRAM, ${DISK_SIZE}MB disk"
    echo "    Network: NAT (eth0) + Host-Only (eth1 @ $IP)"
    echo "    Start VM: VBoxManage startvm $VM_NAME --type gui"
}

# Create Virtual Machines
echo "[*] Starting VM creation..."
echo ""

# Windows 10 (4 GB RAM, 30 GB disk)
create_vm "Windows10" 4096 128 "$WIN10_ISO" "192.168.56.10" 30720

# Kali Linux (2 GB RAM, 30 GB disk)
create_vm "Kali" 2048 64 "$KALI_ISO" "192.168.56.20" 30720

# Android-x86 (1 GB RAM, 8 GB disk)
create_vm "Android" 1024 32 "$ANDROID_ISO" "192.168.56.30" 8192

# Summary
echo ""
echo "========================================"
echo "VM Creation Summary"
echo "========================================"
echo ""
echo "VMs created:"
$VBOX_MANAGE list vms | grep -E "(Windows10|Kali|Android)"

echo ""
echo "[✓] All VMs created successfully!"
echo ""
echo "NEXT STEPS:"
echo "1. Start each VM to begin OS installation:"
echo "   VBoxManage startvm Windows10 --type gui"
echo "   VBoxManage startvm Kali --type gui"
echo "   VBoxManage startvm Android --type gui"
echo ""
echo "2. During installation, configure your system with:"
echo "   - Hostname: Windows10 / Kali / Android"
echo "   - Disk: Use entire disk (auto-partitioning okay)"
echo ""
echo "3. After OS installation, set static IPs on eth1 (Host-Only):"
echo "   Windows10: 192.168.56.10/24"
echo "   Kali:      192.168.56.20/24"
echo "   Android:   192.168.56.30/24"
echo ""
echo "4. Create clean snapshots after OS setup:"
echo "   VBoxManage snapshot Windows10 take 'Clean'"
echo "   VBoxManage snapshot Kali take 'Clean'"
echo "   VBoxManage snapshot Android take 'Clean'"
echo ""
echo "5. Test network connectivity from host:"
echo "   ping 192.168.56.10  (Windows10)"
echo "   ping 192.168.56.20  (Kali)"
echo "   ping 192.168.56.30  (Android)"
echo ""
echo "See docs/WEEK2_VM_CREATION.md for detailed instructions."
echo "========================================"
