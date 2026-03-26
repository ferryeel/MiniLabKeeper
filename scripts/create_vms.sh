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
    
    # Create virtual hard disk
    local DISK_PATH="$VM_PATH/$VM_NAME/${VM_NAME}_disk.vdi"
    mkdir -p "$(dirname "$DISK_PATH")"
    $VBOX_MANAGE createhd --filename "$DISK_PATH" --size 30720 --format VDI
    
    # Attach storage controller
    $VBOX_MANAGE storagectl "$VM_NAME" --name "IDE" --add ide --controller PIIX4
    $VBOX_MANAGE storageattach "$VM_NAME" --storagectl "IDE" --port 0 --device 0 \
        --type hdd --medium "$DISK_PATH"
    
    # Attach ISO
    $VBOX_MANAGE storagectl "$VM_NAME" --name "IDE" --add ide
    $VBOX_MANAGE storageattach "$VM_NAME" --storagectl "IDE" --port 1 --device 0 \
        --type dvddrive --medium "$ISO_FILE"
    
    echo "[✓] VM '$VM_NAME' created successfully"
    echo "[*] Start VM: VBoxManage startvm $VM_NAME --type headless"
}

# Create Virtual Machines
# Note: You need to adjust paths and settings based on your actual ISO files and preferences

echo ""
echo "[*] Note: VM creation requires ISO files to be present."
echo "[*] Update the ISO paths in this script before running."
echo ""
echo "[!] This is a template script. Manual VM creation via VirtualBox GUI is recommended for initial setup."
echo "[!] See docs/VM_CREATION.md for detailed step-by-step instructions."

echo ""
echo "========================================"
echo "Script Note:"
echo "This script provides helpers for VM automation."
echo "For Week 1-2, use VirtualBox GUI for VM creation:"
echo "  1. File → New → Create Virtual Machine"
echo "  2. Configure 2 network adapters (NAT + Host-Only)"
echo "  3. Assign static IPs (Windows: 192.168.56.10, Kali: 192.168.56.20, etc.)"
echo "========================================"
