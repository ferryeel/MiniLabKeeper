"""
Mini-LabKeeper: Flask Dashboard for Virtual Lab & Exploit Automation
Author: Feriel
Date: 2026-03-26
"""

from flask import Flask, render_template, jsonify, request
from datetime import datetime
import json
import os
import subprocess
import logging

# Initialize Flask app
app = Flask(__name__, template_folder='templates')

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Constants
STATUS_FILE = 'status.json'
LOGS_DIR = 'logs'
VM_NAMES = ['Windows10', 'Kali', 'Android']


def load_status():
    """Load VM status from JSON file."""
    if os.path.exists(STATUS_FILE):
        with open(STATUS_FILE, 'r') as f:
            return json.load(f)
    return _default_status()


def save_status(status):
    """Save VM status to JSON file."""
    with open(STATUS_FILE, 'w') as f:
        json.dump(status, f, indent=2)


def _default_status():
    """Return default status structure."""
    return {
        "vms": {
            "Windows": {"name": "Windows10", "ip": "192.168.56.10", "status": "stopped"},
            "Kali": {"name": "Kali", "ip": "192.168.56.20", "status": "stopped"},
            "Android": {"name": "Android", "ip": "192.168.56.30", "status": "stopped"},
        },
        "last_attack": {"date": None, "success": None, "duration": None},
    }


def get_vm_status_from_vboxmanage(vm_name):
    """Get actual VM status from VBoxManage."""
    try:
        result = subprocess.run(
            ['VBoxManage', 'showvminfo', vm_name, '--machinereadable'],
            capture_output=True,
            text=True,
            timeout=5
        )
        
        if 'VMState="running"' in result.stdout:
            return 'running'
        elif 'VMState="poweroff"' in result.stdout:
            return 'stopped'
        else:
            return 'unknown'
    except Exception as e:
        logger.error(f"Error checking VM status for {vm_name}: {e}")
        return 'unknown'


@app.route('/')
def dashboard():
    """Main dashboard view - display VM status & controls."""
    try:
        status = load_status()
        
        # Update VM statuses from VBoxManage
        for vm_key, vm_info in status['vms'].items():
            vm_info['status'] = get_vm_status_from_vboxmanage(vm_info['name'])
        
        save_status(status)
        
        return render_template('dashboard.html', vms=status['vms'], last_attack=status['last_attack'])
    except Exception as e:
        logger.error(f"Error loading dashboard: {e}")
        return jsonify({'error': str(e)}), 500


@app.route('/vm/<vm_name>/start', methods=['POST'])
def start_vm(vm_name):
    """Start a virtual machine."""
    try:
        logger.info(f"Starting VM: {vm_name}")
        
        # Check if VM already running
        current_status = get_vm_status_from_vboxmanage(vm_name)
        if current_status == 'running':
            return jsonify({'error': f"VM '{vm_name}' is already running"}), 400
        
        # Start VM
        result = subprocess.run(
            ['VBoxManage', 'startvm', vm_name, '--type', 'headless'],
            capture_output=True,
            text=True,
            timeout=10
        )
        
        if result.returncode == 0:
            logger.info(f"VM {vm_name} started successfully")
            status = load_status()
            status['vms'][vm_name.split('10' if '10' in vm_name else '')[0]]['status'] = 'running'
            save_status(status)
            return jsonify({'success': True, 'message': f"VM '{vm_name}' started"}), 200
        else:
            return jsonify({'error': result.stderr}), 500
    except Exception as e:
        logger.error(f"Error starting VM {vm_name}: {e}")
        return jsonify({'error': str(e)}), 500


@app.route('/vm/<vm_name>/stop', methods=['POST'])
def stop_vm(vm_name):
    """Stop a virtual machine."""
    try:
        logger.info(f"Stopping VM: {vm_name}")
        
        # Check if VM already stopped
        current_status = get_vm_status_from_vboxmanage(vm_name)
        if current_status == 'stopped':
            return jsonify({'error': f"VM '{vm_name}' is already stopped"}), 400
        
        # Stop VM
        result = subprocess.run(
            ['VBoxManage', 'controlvm', vm_name, 'poweroff'],
            capture_output=True,
            text=True,
            timeout=10
        )
        
        if result.returncode == 0:
            logger.info(f"VM {vm_name} stopped successfully")
            status = load_status()
            vm_key = 'Windows' if 'Windows' in vm_name else ('Kali' if 'Kali' in vm_name else 'Android')
            status['vms'][vm_key]['status'] = 'stopped'
            save_status(status)
            return jsonify({'success': True, 'message': f"VM '{vm_name}' stopped"}), 200
        else:
            return jsonify({'error': result.stderr}), 500
    except Exception as e:
        logger.error(f"Error stopping VM {vm_name}: {e}")
        return jsonify({'error': str(e)}), 500


@app.route('/lab/attack', methods=['POST'])
def run_attack():
    """Trigger the MS17-010 exploitation attack."""
    try:
        logger.info("Starting MS17-010 attack sequence")
        
        # Ensure logs directory exists
        os.makedirs(LOGS_DIR, exist_ok=True)
        
        # Run attack script
        if not os.path.exists('scripts/run_attack.sh'):
            return jsonify({'error': 'Attack script not found: scripts/run_attack.sh'}), 404
        
        start_time = datetime.utcnow()
        result = subprocess.run(
            ['bash', 'scripts/run_attack.sh'],
            capture_output=True,
            text=True,
            timeout=300  # 5 minute timeout
        )
        end_time = datetime.utcnow()
        duration = (end_time - start_time).total_seconds()
        
        # Save output to log file
        log_content = f"""
=== MS17-010 EternalBlue Attack Log ===
Timestamp: {start_time.isoformat()}
Duration: {duration:.2f} seconds
Return Code: {result.returncode}
Status: {'SUCCESS' if result.returncode == 0 else 'FAILED'}

--- STDOUT ---
{result.stdout}

--- STDERR ---
{result.stderr}
=== End Log ===
"""
        
        log_file = os.path.join(LOGS_DIR, 'latest.txt')
        with open(log_file, 'w') as f:
            f.write(log_content)
        
        # Update status.json
        status = load_status()
        status['last_attack'] = {
            'date': start_time.isoformat(),
            'success': result.returncode == 0,
            'duration': duration
        }
        save_status(status)
        
        logger.info(f"Attack completed with return code: {result.returncode}")
        return jsonify({
            'success': result.returncode == 0,
            'message': 'Attack executed',
            'return_code': result.returncode,
            'duration': duration,
            'log_file': log_file
        }), 200
        
    except subprocess.TimeoutExpired:
        logger.error("Attack script timeout")
        return jsonify({'error': 'Attack execution timeout (5 minutes exceeded)'}), 500
    except Exception as e:
        logger.error(f"Error running attack: {e}")
        return jsonify({'error': str(e)}), 500


@app.route('/log', methods=['GET'])
def view_logs():
    """Display latest attack logs."""
    try:
        log_file = os.path.join(LOGS_DIR, 'latest.txt')
        
        if not os.path.exists(log_file):
            return render_template('logs.html', log_content='No attack logs yet. Run an attack to see logs here.')
        
        with open(log_file, 'r') as f:
            log_content = f.read()
        
        return render_template('logs.html', log_content=log_content)
    except Exception as e:
        logger.error(f"Error reading logs: {e}")
        return render_template('logs.html', log_content=f'Error reading logs: {e}')


@app.route('/api/status', methods=['GET'])
def api_status():
    """JSON API endpoint for current status."""
    try:
        status = load_status()
        
        # Update VM statuses
        for vm_key, vm_info in status['vms'].items():
            vm_info['status'] = get_vm_status_from_vboxmanage(vm_info['name'])
        
        return jsonify(status), 200
    except Exception as e:
        logger.error(f"Error fetching API status: {e}")
        return jsonify({'error': str(e)}), 500


if __name__ == '__main__':
    # Ensure directories exist
    os.makedirs(LOGS_DIR, exist_ok=True)
    
    # Initialize status file if not exists
    if not os.path.exists(STATUS_FILE):
        save_status(_default_status())
    
    logger.info("Starting Mini-LabKeeper Flask Dashboard")
    logger.info("Dashboard available at: http://127.0.0.1:5000")
    
    # Run Flask app
    app.run(debug=True, host='127.0.0.1', port=5000)
