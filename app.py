#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Mini-LabKeeper Flask Dashboard
Manages VirtualBox VMs and orchestrates exploitation scenarios

Author: Feriel
Date: 2026-03-26
Version: 0.1
"""

import os
import sys
import json
import subprocess
import logging
from pathlib import Path
from datetime import datetime
from flask import Flask, render_template, jsonify, request
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Initialize Flask app
app = Flask(__name__, template_folder='templates')
app.config['SECRET_KEY'] = os.getenv('SECRET_KEY', 'dev-key-change-in-production')

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/flask_app.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

# Project configuration
PROJECT_ROOT = Path(__file__).parent
VBOXMANAGE = os.getenv(
    'VBOXMANAGE',
    r"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
)

if not os.path.exists(VBOXMANAGE) and sys.platform != 'win32':
    # Try WSL path
    VBOXMANAGE = "/mnt/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"

# VM Configuration
VMS = {
    'Windows10': {
        'ip': '192.168.56.10',
        'name': 'Windows 10 (Target)',
        'os': 'Windows',
        'icon': '🪟',
        'color': 'primary'
    },
    'Kali': {
        'ip': '192.168.56.20',
        'name': 'Kali Linux (Attacker)',
        'os': 'Linux',
        'icon': '🐧',
        'color': 'danger'
    },
    'Android': {
        'ip': '192.168.56.30',
        'name': 'Android-x86',
        'os': 'Android',
        'icon': '📱',
        'color': 'success'
    }
}

# ============================================================================
# Utility Functions
# ============================================================================

def run_command(cmd, timeout=30):
    """
    Execute a command and return output
    
    Args:
        cmd: Command list or string to execute
        timeout: Max execution time in seconds
    
    Returns:
        dict: {'success': bool, 'output': str, 'error': str, 'returncode': int}
    """
    try:
        if isinstance(cmd, str):
            cmd = cmd.split()
        
        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
            shell=False
        )
        
        return {
            'success': result.returncode == 0,
            'output': result.stdout,
            'error': result.stderr,
            'returncode': result.returncode
        }
    except subprocess.TimeoutExpired:
        return {
            'success': False,
            'output': '',
            'error': f'Command timed out after {timeout} seconds',
            'returncode': 124
        }
    except Exception as e:
        return {
            'success': False,
            'output': '',
            'error': str(e),
            'returncode': -1
        }

def get_vm_status(vm_name):
    """
    Get status of a VM
    
    Returns:
        dict: VM status information
    """
    try:
        cmd = [VBOXMANAGE, 'showvminfo', vm_name, '--machinereadable']
        result = run_command(cmd, timeout=5)
        
        if not result['success']:
            logger.warning(f"Failed to get status for {vm_name}")
            return {
                'name': vm_name,
                'state': 'error',
                'uptime': None,
                'ip': VMS[vm_name]['ip'],
                'memory': 'N/A',
                'cpus': 'N/A'
            }
        
        # Parse output
        output_dict = {}
        for line in result['output'].split('\n'):
            if '=' in line:
                key, value = line.split('=', 1)
                output_dict[key] = value.strip('"')
        
        state = output_dict.get('VMState', 'poweroff')
        
        return {
            'name': vm_name,
            'state': 'running' if state == 'running' else 'stopped',
            'uptime': output_dict.get('UptimeSec', '0'),
            'ip': VMS[vm_name]['ip'],
            'memory': output_dict.get('memory', 'N/A'),
            'cpus': output_dict.get('cpus', 'N/A')
        }
    except Exception as e:
        logger.error(f"Error getting VM status: {e}")
        return {
            'name': vm_name,
            'state': 'error',
            'uptime': None,
            'ip': VMS[vm_name]['ip'],
            'memory': 'N/A',
            'cpus': 'N/A'
        }

def start_vm(vm_name):
    """Start a VM with enhanced error handling"""
    logger.info(f"Starting VM: {vm_name}")
    
    # Check if VM is already running
    status = get_vm_status(vm_name)
    if status['state'] == 'running':
        logger.warning(f"VM {vm_name} is already running")
        return {
            'success': False,
            'output': '',
            'error': f'VM "{vm_name}" is already running. No action needed.',
            'returncode': 1,
            'user_message': 'VM is already running'
        }
    
    cmd = [VBOXMANAGE, 'startvm', vm_name, '--type', 'headless']
    result = run_command(cmd, timeout=30)
    
    if result['success']:
        logger.info(f"VM {vm_name} started successfully")
        result['user_message'] = f'VM "{vm_name}" is starting (allow 30 seconds for boot)'
    else:
        logger.error(f"Failed to start VM {vm_name}: {result['error']}")
        # Parse error for user-friendly message
        if 'not found' in result['error'].lower() or 'does not exist' in result['error'].lower():
            result['user_message'] = f'VM "{vm_name}" not found. Check VM name.'
        elif 'already running' in result['error'].lower():
            result['user_message'] = f'VM "{vm_name}" is already running'
        else:
            result['user_message'] = f'Failed to start VM: {result["error"][:100]}'
    
    return result

def stop_vm(vm_name):
    """Stop a VM gracefully with enhanced error handling"""
    logger.info(f"Stopping VM: {vm_name}")
    
    # Check if VM is already stopped
    status = get_vm_status(vm_name)
    if status['state'] == 'stopped':
        logger.warning(f"VM {vm_name} is already stopped")
        return {
            'success': False,
            'output': '',
            'error': f'VM "{vm_name}" is already stopped',
            'returncode': 1,
            'user_message': 'VM is already stopped'
        }
    
    cmd = [VBOXMANAGE, 'controlvm', vm_name, 'acpipowerbutton']
    result = run_command(cmd, timeout=30)
    
    if result['success']:
        logger.info(f"VM {vm_name} stop signal sent")
        result['user_message'] = f'Stop signal sent to "{vm_name}" (allow 10 seconds for shutdown)'
    else:
        logger.error(f"Failed to stop VM {vm_name}: {result['error']}")
        result['user_message'] = f'Failed to stop VM: {result["error"][:100]}'
    
    return result

def force_stop_vm(vm_name):
    """Force stop a VM with enhanced error handling"""
    logger.info(f"Force stopping VM: {vm_name}")
    
    # Check if VM is already stopped
    status = get_vm_status(vm_name)
    if status['state'] == 'stopped':
        logger.warning(f"VM {vm_name} is already stopped")
        return {
            'success': False,
            'output': '',
            'error': f'VM "{vm_name}" is already stopped',
            'returncode': 1,
            'user_message': 'VM is already stopped'
        }
    
    cmd = [VBOXMANAGE, 'controlvm', vm_name, 'poweroff']
    result = run_command(cmd, timeout=10)
    
    if result['success']:
        logger.info(f"VM {vm_name} force stopped")
        result['user_message'] = f'VM "{vm_name}" has been force stopped'
    else:
        logger.error(f"Failed to force stop VM {vm_name}: {result['error']}")
        result['user_message'] = f'Failed to force stop VM: {result["error"][:100]}'
    
    return result

# ============================================================================
# Flask Routes
# ============================================================================

@app.route('/')
def index():
    """Display main dashboard"""
    try:
        # Get status of all VMs
        vm_statuses = {}
        for vm_name in VMS.keys():
            vm_statuses[vm_name] = get_vm_status(vm_name)
        
        return render_template(
            'dashboard.html',
            vms=VMS,
            vm_statuses=vm_statuses,
            timestamp=datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        )
    except Exception as e:
        logger.error(f"Error rendering dashboard: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/vms', methods=['GET'])
def api_vms():
    """Get VM status as JSON"""
    try:
        vm_statuses = {}
        for vm_name in VMS.keys():
            vm_statuses[vm_name] = get_vm_status(vm_name)
        
        return jsonify({
            'vms': VMS,
            'statuses': vm_statuses,
            'timestamp': datetime.now().isoformat()
        }), 200
    except Exception as e:
        logger.error(f"Error fetching VM status: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/vm/<vm_name>/start', methods=['POST'])
def start(vm_name):
    """Start a VM (POST request)"""
    if vm_name not in VMS:
        return jsonify({'error': f'Unknown VM: {vm_name}'}), 400
    
    result = start_vm(vm_name)
    
    return jsonify({
        'success': result['success'],
        'message': f"VM {vm_name} start signal sent" if result['success'] else result['error'],
        'output': result['output'],
        'error': result['error']
    }), 200 if result['success'] else 500

@app.route('/vm/<vm_name>/stop', methods=['POST'])
def stop(vm_name):
    """Stop a VM gracefully (POST request)"""
    if vm_name not in VMS:
        return jsonify({'error': f'Unknown VM: {vm_name}'}), 400
    
    result = stop_vm(vm_name)
    
    return jsonify({
        'success': result['success'],
        'message': f"VM {vm_name} stop signal sent" if result['success'] else result['error'],
        'output': result['output'],
        'error': result['error']
    }), 200 if result['success'] else 500

@app.route('/vm/<vm_name>/kill', methods=['POST'])
def kill(vm_name):
    """Force stop a VM (POST request)"""
    if vm_name not in VMS:
        return jsonify({'error': f'Unknown VM: {vm_name}'}), 400
    
    result = force_stop_vm(vm_name)
    
    return jsonify({
        'success': result['success'],
        'message': f"VM {vm_name} force stopped" if result['success'] else result['error'],
        'output': result['output'],
        'error': result['error']
    }), 200 if result['success'] else 500

@app.route('/lab/attack', methods=['POST'])
def attack():
    """Trigger MS17-010 exploitation with comprehensive error checking"""
    try:
        logger.info("Attack initiated from dashboard")
        
        # Check if both target and attacker are running
        windows_status = get_vm_status('Windows10')
        kali_status = get_vm_status('Kali')
        
        if windows_status['state'] != 'running':
            logger.warning("Attack initiation failed: Windows10 not running")
            return jsonify({
                'status': 'error',
                'message': 'Target VM (Windows10) must be running',
                'user_message': 'Please start Windows10 from the dashboard and wait ~30 seconds for it to fully boot'
            }), 400
        
        if kali_status['state'] != 'running':
            logger.warning("Attack initiation failed: Kali not running")
            return jsonify({
                'status': 'error',
                'message': 'Attacker VM (Kali) must be running',
                'user_message': 'Please start Kali from the dashboard and wait ~20 seconds for it to fully boot'
            }), 400
        
        # Check if Metasploit is installed on Kali
        logger.info("Checking for Metasploit Framework on Kali...")
        kali_ssh_host = os.getenv('KALI_SSH_HOST', '192.168.56.20')
        kali_ssh_user = os.getenv('KALI_SSH_USER', 'root')
        kali_ssh_pass = os.getenv('KALI_SSH_PASS', 'toor')
        
        msfconsole_check = run_command(
            ['ssh', f'{kali_ssh_user}@{kali_ssh_host}', 'which msfconsole'],
            timeout=10
        )
        
        if not msfconsole_check['success']:
            logger.error("Metasploit Framework not found on Kali")
            return jsonify({
                'status': 'error',
                'message': 'Metasploit Framework not installed on Kali VM',
                'user_message': 'Metasploit is not installed. SSH to Kali and run: apt update && apt install -y metasploit-framework',
                'technical_details': f'msfconsole check failed: {msfconsole_check.get("error", "unknown error")}'
            }), 400
        
        logger.info("Metasploit Framework verified on Kali")
        
        # Check if Windows10 SMB service is reachable on port 445
        logger.info("Checking Windows10 SMB connectivity...")
        windows_host = os.getenv('WINDOWS_HOST', '192.168.56.10')
        smb_check = run_command(
            ['bash', '-c', f'timeout 5 bash -c "echo > /dev/tcp/{windows_host}/445" 2>/dev/null && echo "open" || echo "closed"'],
            timeout=10
        )
        
        if 'closed' in smb_check['output'].lower():
            logger.warning(f"SMB port 445 not reachable on {windows_host}")
            return jsonify({
                'status': 'error',
                'message': f'SMB service (port 445) not reachable on Windows10 ({windows_host})',
                'user_message': 'Windows10 SMB service is not responding. Ensure Windows10 is fully booted and the firewall allows SMB traffic.',
                'technical_details': 'Port 445 connection test failed'
            }), 400
        
        logger.info("Windows10 SMB service verified")
        
        # Run the attack script
        attack_script = PROJECT_ROOT / 'scripts' / 'run_attack.sh'
        if not attack_script.exists():
            logger.error(f"Attack script not found at {attack_script}")
            return jsonify({
                'status': 'error',
                'message': 'Attack script not found',
                'user_message': 'System configuration error: run_attack.sh not found'
            }), 500
        
        logger.info(f"Executing attack script: {attack_script}")
        
        # For Windows, try bash via WSL or Git Bash
        if sys.platform == 'win32':
            cmd = ['bash', str(attack_script)]
        else:
            cmd = ['bash', str(attack_script)]
        
        result = run_command(cmd, timeout=300)
        
        # Log the output
        logger.info(f"Attack execution completed with return code: {result['returncode']}")
        if result['output']:
            logger.info(f"Attack output (first 500 chars): {result['output'][:500]}")
        if result['error']:
            logger.error(f"Attack stderr: {result['error'][:500]}")
        
        return jsonify({
            'status': 'success' if result['success'] else 'failed',
            'returncode': result['returncode'],
            'output': result['output'],
            'error': result['error'],
            'user_message': 'Attack completed. Check logs for details.' if result['success'] else 'Attack encountered an error. Check logs for details.'
        }), 200 if result['success'] else 500
        
    except Exception as e:
        logger.error(f"Attack failed with exception: {e}", exc_info=True)
        return jsonify({
            'status': 'error',
            'message': str(e),
            'user_message': f'Unexpected error: {str(e)}. Check logs for details.'
        }), 500

@app.route('/log')
def view_log():
    """View attack logs"""
    try:
        log_file = PROJECT_ROOT / 'logs' / 'latest.txt'
        
        if not log_file.exists():
            content = "No attack logs yet. Launch an attack from the dashboard to generate logs."
        else:
            with open(log_file, 'r') as f:
                content = f.read()
        
        return render_template(
            'logs.html',
            log_content=content,
            log_file=str(log_file)
        ), 200
    except Exception as e:
        logger.error(f"Error reading log: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/health')
def health():
    """Health check endpoint"""
    return jsonify({
        'status': 'ok',
        'timestamp': datetime.now().isoformat(),
        'version': '0.1'
    }), 200

@app.errorhandler(404)
def not_found(error):
    """Handle 404 errors"""
    return jsonify({'error': 'Route not found'}), 404

@app.errorhandler(500)
def internal_error(error):
    """Handle 500 errors"""
    logger.error(f"Internal server error: {error}")
    return jsonify({'error': 'Internal server error'}), 500

# ============================================================================
# Entry point
# ============================================================================

if __name__ == '__main__':
    # Create necessary directories
    logs_dir = PROJECT_ROOT / 'logs'
    templates_dir = PROJECT_ROOT / 'templates'
    logs_dir.mkdir(exist_ok=True)
    templates_dir.mkdir(exist_ok=True)
    
    logger.info("=" * 70)
    logger.info("Mini-LabKeeper Flask Dashboard")
    logger.info("=" * 70)
    logger.info(f"Project root: {PROJECT_ROOT}")
    logger.info(f"VBoxManage path: {VBOXMANAGE}")
    logger.info(f"Registered VMs: {', '.join(VMS.keys())}")
    logger.info("=" * 70)
    logger.info("Starting Flask development server...")
    logger.info("Access dashboard at: http://127.0.0.1:5000")
    logger.info("=" * 70)
    
    # Run the Flask app
    app.run(
        host='127.0.0.1',
        port=5000,
        debug=os.getenv('FLASK_ENV') == 'development',
        use_reloader=True
    )
