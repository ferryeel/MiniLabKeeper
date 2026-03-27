# Week 4: Flask Web Dashboard Prototype

## Objectives

Build a web-based dashboard to:
- Display status of all VMs (Windows10, Kali, Android)
- Control VMs (Start/Stop buttons)
- View attack logs in real-time
- Trigger MS17-010 exploitation with one click

## Architecture

```
┌─────────────────────────────────────┐
│   Web Browser (http://localhost:5000)│
│   ┌─────────────────────────────── ┐│
│   │  Dashboard (Bootstrap UI)       ││
│   │  ├─ VM Status Cards             ││
│   │  ├─ Start/Stop Buttons (POST)   ││
│   │  ├─ Attack Button               ││
│   │  └─ Log Viewer Panel            ││
│   └─────────────────────────────── ┘│
└──────────────┬──────────────────────┘
               │ HTTP/AJAX
        ┌──────▼──────────┐
        │  Flask App      │
        │  (app.py)       │
        │                 │
        │ Routes:         │
        │ GET  /          │ ← Dashboard + VM status
        │ GET  /api/vms   │ ← JSON: VM list/status
        │ POST /vm/start  │ ← Start VM
        │ POST /vm/stop   │ ← Stop VM
        │ POST /lab/attack│ ← Trigger exploit
        │ GET  /log       │ ← View logs
        └────────┬────────┘
                 │ subprocess
        ┌────────▼──────────────────────┐
        │  VBoxManage Commands           │
        │  & Attack Scripts              │
        └────────┬──────────────────────┘
                 │
        ┌────────▼──────────────┐
        │  VirtualBox VMs        │
        │  ├─ Windows10 (target) │
        │  ├─ Kali (attacker)    │
        │  └─ Android            │
        └────────────────────────┘
```

---

## Part 1: Environment Setup

### 1.1 Create Python Virtual Environment

**Windows PowerShell (in project root):**

```powershell
# Navigate to project
cd "D:\Semestre 2\stage\mini-labkeeper"

# Create virtual environment
python -m venv venv

# Activate it
.\venv\Scripts\Activate.ps1

# Update package manager
pip install --upgrade pip setuptools wheel
```

**Linux/WSL:**

```bash
cd ~/mini-labkeeper
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip setuptools wheel
```

### 1.2 Install Flask Dependencies

Create `requirements.txt`:

```txt
Flask==2.3.2
Flask-Bootstrap==3.3.7.1
Werkzeug==2.3.6
Jinja2==3.1.2
python-dotenv==1.0.0
```

Install dependencies:

```bash
# Activate venv first
pip install -r requirements.txt
```

---

## Part 2: Flask Application Structure

### 2.1 Create the Main Application (app.py)

Create `mini-labkeeper/app.py` with the following structure:

```python
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Mini-LabKeeper Flask Dashboard
Manages VirtualBox VMs and orchestrates exploitation scenarios
"""

import os
import sys
import json
import subprocess
import logging
from pathlib import Path
from datetime import datetime
from flask import Flask, render_template, jsonify, request, send_file
from flask_bootstrap import Bootstrap
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Initialize Flask app
app = Flask(__name__)
app.config['SECRET_KEY'] = os.getenv('SECRET_KEY', 'dev-key-change-in-production')
Bootstrap(app)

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
            timeout=timeout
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
        dict: {
            'name': str,
            'state': 'running'|'stopped'|'error',
            'uptime': str or None,
            'ip': str
        }
    """
    try:
        cmd = [VBOXMANAGE, 'showvminfo', vm_name, '--machinereadable']
        result = run_command(cmd, timeout=5)
        
        if not result['success']:
            return {
                'name': vm_name,
                'state': 'error',
                'uptime': None,
                'ip': VMS[vm_name]['ip']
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
            'ip': VMS[vm_name]['ip']
        }

def start_vm(vm_name):
    """Start a VM"""
    logger.info(f"Starting VM: {vm_name}")
    cmd = [VBOXMANAGE, 'startvm', vm_name, '--type', 'headless']
    result = run_command(cmd, timeout=30)
    
    if result['success']:
        logger.info(f"VM {vm_name} started successfully")
    else:
        logger.error(f"Failed to start VM {vm_name}: {result['error']}")
    
    return result

def stop_vm(vm_name):
    """Stop a VM gracefully"""
    logger.info(f"Stopping VM: {vm_name}")
    cmd = [VBOXMANAGE, 'controlvm', vm_name, 'acpipowerbutton']
    result = run_command(cmd, timeout=30)
    
    if result['success']:
        logger.info(f"VM {vm_name} stop signal sent")
    else:
        logger.error(f"Failed to stop VM {vm_name}: {result['error']}")
    
    return result

def force_stop_vm(vm_name):
    """Force stop a VM"""
    logger.info(f"Force stopping VM: {vm_name}")
    cmd = [VBOXMANAGE, 'controlvm', vm_name, 'poweroff']
    result = run_command(cmd, timeout=10)
    
    if result['success']:
        logger.info(f"VM {vm_name} force stopped")
    else:
        logger.error(f"Failed to force stop VM {vm_name}: {result['error']}")
    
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
    """Trigger MS17-010 exploitation"""
    try:
        logger.info("Attack initiated from dashboard")
        
        # Check if both target and attacker are running
        windows_status = get_vm_status('Windows10')
        kali_status = get_vm_status('Kali')
        
        if windows_status['state'] != 'running':
            return jsonify({
                'status': 'error',
                'message': 'Target VM (Windows10) must be running'
            }), 400
        
        if kali_status['state'] != 'running':
            return jsonify({
                'status': 'error',
                'message': 'Attacker VM (Kali) must be running'
            }), 400
        
        # Run the attack script
        attack_script = PROJECT_ROOT / 'scripts' / 'run_attack.sh'
        if not attack_script.exists():
            return jsonify({
                'status': 'error',
                'message': 'Attack script not found'
            }), 500
        
        result = run_command(['bash', str(attack_script)], timeout=300)
        
        # Log the output
        logger.info(f"Attack output: {result['output']}")
        if result['error']:
            logger.error(f"Attack error: {result['error']}")
        
        return jsonify({
            'status': 'success' if result['success'] else 'failed',
            'returncode': result['returncode'],
            'output': result['output'],
            'error': result['error']
        }), 200 if result['success'] else 500
        
    except Exception as e:
        logger.error(f"Attack failed: {e}")
        return jsonify({
            'status': 'error',
            'message': str(e)
        }), 500

@app.route('/log')
def view_log():
    """View attack logs"""
    try:
        log_file = PROJECT_ROOT / 'logs' / 'first_attack.txt'
        
        if not log_file.exists():
            return "No attack logs yet", 404
        
        with open(log_file, 'r') as f:
            content = f.read()
        
        return render_template(
            'log_viewer.html',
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
    # Create logs directory if it doesn't exist
    logs_dir = PROJECT_ROOT / 'logs'
    logs_dir.mkdir(exist_ok=True)
    
    logger.info("Starting Mini-LabKeeper Flask Dashboard")
    logger.info(f"Project root: {PROJECT_ROOT}")
    logger.info(f"VBoxManage path: {VBOXMANAGE}")
    logger.info(f"Registered VMs: {', '.join(VMS.keys())}")
    
    # Run the Flask app
    app.run(
        host='127.0.0.1',
        port=5000,
        debug=os.getenv('FLASK_ENV') == 'development',
        use_reloader=True
    )
```

---

## Part 3: HTML Templates

### 3.1 Create Template Directory Structure

```
templates/
  ├─ base.html          (Base template with Bootstrap)
  ├─ dashboard.html     (Main dashboard with VM cards)
  ├─ log_viewer.html    (Log/transcript viewer)
  └─ error.html         (Error page)
```

### 3.2 Create `templates/base.html`

Base template with Bootstrap 5:

```html
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{% block title %}Mini-LabKeeper Dashboard{% endblock %}</title>
    
    <!-- Bootstrap 5 CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.1.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.7.2/font/bootstrap-icons.css">
    
    <style>
        :root {
            --primary-color: #0d6efd;
            --danger-color: #dc3545;
            --success-color: #198754;
            --dark-bg: #1a1d29;
        }
        
        body {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
        }
        
        .navbar {
            background: rgba(0, 0, 0, 0.7) !important;
            backdrop-filter: blur(10px);
            border-bottom: 2px solid rgba(255, 255, 255, 0.1);
        }
        
        .navbar-brand {
            font-weight: bold;
            font-size: 1.5rem;
            color: #fff !important;
        }
        
        .container-main {
            margin-top: 2rem;
            margin-bottom: 2rem;
        }
        
        .card {
            background: rgba(255, 255, 255, 0.95);
            border: 1px solid rgba(255, 255, 255, 0.2);
            box-shadow: 0 8px 32px 0 rgba(31, 38, 135, 0.37);
            backdrop-filter: blur(4px);
            border-radius: 10px;
            transition: all 0.3s ease;
        }
        
        .card:hover {
            transform: translateY(-5px);
            box-shadow: 0 12px 40px 0 rgba(31, 38, 135, 0.5);
        }
        
        .btn {
            border-radius: 8px;
            padding: 0.6rem 1.5rem;
            font-weight: 500;
            transition: all 0.3s ease;
        }
        
        .btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.2);
        }
        
        .badge {
            padding: 0.5rem 1rem;
            font-weight: 600;
            border-radius: 20px;
        }
        
        .status-badge {
            font-size: 0.9rem;
        }
        
        .status-running {
            background: linear-gradient(135deg, #00b894 0%, #0984e3 100%);
            color: white;
        }
        
        .status-stopped {
            background: linear-gradient(135deg, #dd5e89 0%, #f7931e 100%);
            color: white;
        }
        
        .status-error {
            background: linear-gradient(135deg, #e74c3c 0%, #c0392b 100%);
            color: white;
        }
        
        .vm-card {
            border-left: 4px solid #667eea;
        }
        
        .footer {
            background: rgba(0, 0, 0, 0.7);
            color: #fff;
            padding: 2rem 0;
            margin-top: 3rem;
            text-align: center;
            border-top: 1px solid rgba(255, 255, 255, 0.1);
        }
    </style>
    
    {% block extra_css %}{% endblock %}
</head>
<body>
    <!-- Navigation -->
    <nav class="navbar navbar-dark navbar-expand-lg sticky-top">
        <div class="container-fluid">
            <a class="navbar-brand" href="/">
                <i class="bi bi-shield-check"></i> Mini-LabKeeper
            </a>
            <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#navbarNav">
                <span class="navbar-toggler-icon"></span>
            </button>
            <div class="collapse navbar-collapse" id="navbarNav">
                <ul class="navbar-nav ms-auto">
                    <li class="nav-item"><a class="nav-link" href="/">Dashboard</a></li>
                    <li class="nav-item"><a class="nav-link" href="/log">Logs</a></li>
                    <li class="nav-item"><a class="nav-link" href="/health">Health</a></li>
                </ul>
            </div>
        </div>
    </nav>
    
    <!-- Main Content -->
    <main class="container-fluid container-main">
        {% block content %}{% endblock %}
    </main>
    
    <!-- Footer -->
    <footer class="footer">
        <p>Mini-LabKeeper v0.1 | Cybersecurity Lab Management System</p>
        <small>Last Updated: {{ timestamp }}</small>
    </footer>
    
    <!-- Bootstrap JS -->
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.1.3/dist/js/bootstrap.bundle.min.js"></script>
    
    {% block extra_js %}{% endblock %}
</body>
</html>
```

### 3.3 Create `templates/dashboard.html`

Main dashboard with VM cards:

```html
{% extends "base.html" %}

{% block title %}Dashboard - Mini-LabKeeper{% endblock %}

{% block content %}
<div class="container-lg">
    <!-- Header -->
    <div class="row mb-4">
        <div class="col-md-8">
            <h1 class="mb-2" style="color: white;">
                <i class="bi bi-speedometer2"></i> Lab Dashboard
            </h1>
            <p class="text-white-50">Virtual Lab Network: 192.168.56.0/24</p>
        </div>
        <div class="col-md-4 text-end">
            <button class="btn btn-light" onclick="refreshStatus()">
                <i class="bi bi-arrow-clockwise"></i> Refresh
            </button>
        </div>
    </div>
    
    <!-- VM Cards Row -->
    <div class="row g-4 mb-4">
        {% for vm_id, vm_info in vms.items() %}
        <div class="col-md-4">
            <div class="card vm-card h-100">
                <div class="card-header bg-light border-bottom">
                    <div class="d-flex justify-content-between align-items-center">
                        <div>
                            <h5 class="mb-0">{{ vm_info.name }}</h5>
                            <small class="text-muted">{{ vm_info.ip }}</small>
                        </div>
                        <span class="fs-1">{{ vm_info.icon }}</span>
                    </div>
                </div>
                
                <div class="card-body">
                    {% set status = vm_statuses[vm_id] %}
                    
                    <!-- Status Badge -->
                    <div class="mb-3">
                        {% if status.state == 'running' %}
                        <span class="badge status-badge status-running">
                            <i class="bi bi-play-circle"></i> RUNNING
                        </span>
                        {% elif status.state == 'stopped' %}
                        <span class="badge status-badge status-stopped">
                            <i class="bi bi-stop-circle"></i> STOPPED
                        </span>
                        {% else %}
                        <span class="badge status-badge status-error">
                            <i class="bi bi-exclamation-circle"></i> ERROR
                        </span>
                        {% endif %}
                    </div>
                    
                    <!-- VM Details -->
                    <div class="mb-3">
                        <small class="d-block text-muted">
                            <strong>OS:</strong> {{ vm_info.os }}
                        </small>
                        <small class="d-block text-muted">
                            <strong>CPU:</strong> {{ status.get('cpus', 'N/A') }} cores
                        </small>
                        <small class="d-block text-muted">
                            <strong>Memory:</strong> {{ status.get('memory', 'N/A') }} MB
                        </small>
                    </div>
                </div>
                
                <!-- Action Buttons -->
                <div class="card-footer bg-light">
                    <div class="btn-group w-100" role="group">
                        <button 
                            type="button" 
                            class="btn btn-success btn-sm"
                            onclick="startVM('{{ vm_id }}')"
                            {% if status.state == 'running' %}disabled{% endif %}
                        >
                            <i class="bi bi-play"></i> Start
                        </button>
                        <button 
                            type="button" 
                            class="btn btn-warning btn-sm"
                            onclick="stopVM('{{ vm_id }}')"
                            {% if status.state != 'running' %}disabled{% endif %}
                        >
                            <i class="bi bi-stop"></i> Stop
                        </button>
                        <button 
                            type="button" 
                            class="btn btn-danger btn-sm"
                            onclick="killVM('{{ vm_id }}')"
                            {% if status.state != 'running' %}disabled{% endif %}
                        >
                            <i class="bi bi-x-circle"></i> Kill
                        </button>
                    </div>
                </div>
            </div>
        </div>
        {% endfor %}
    </div>
    
    <!-- Attack Section -->
    <div class="row mb-4">
        <div class="col-md-12">
            <div class="card">
                <div class="card-header bg-danger text-white">
                    <h5 class="mb-0"><i class="bi bi-explosion"></i> Exploitation Module</h5>
                </div>
                <div class="card-body">
                    <h6>MS17-010 EternalBlue Attack</h6>
                    <p class="text-muted mb-3">
                        Automated exploitation of SMB vulnerability on Windows10 target from Kali attacker.
                    </p>
                    <div class="alert alert-info mb-3">
                        <strong>Requirements:</strong>
                        <ul class="mb-0">
                            <li>Windows10 must be running (target)</li>
                            <li>Kali must be running (attacker)</li>
                            <li>Both connected to Host-Only network</li>
                        </ul>
                    </div>
                    <button 
                        class="btn btn-danger btn-lg"
                        onclick="launchAttack()"
                        id="attackBtn"
                    >
                        <i class="bi bi-lightning-charge"></i> Launch Attack
                    </button>
                </div>
            </div>
        </div>
    </div>
    
    <!-- Status Messages -->
    <div id="alertContainer"></div>
</div>

<!-- Loading Modal -->
<div class="modal fade" id="loadingModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-body text-center py-5">
                <div class="spinner-border mb-3" role="status">
                    <span class="visually-hidden">Loading...</span>
                </div>
                <h5 id="loadingText">Processing...</h5>
            </div>
        </div>
    </div>
</div>

{% endblock %}

{% block extra_js %}
<script>
// Show loading modal
function showLoading(text = "Processing...") {
    document.getElementById('loadingText').innerText = text;
    const modal = new bootstrap.Modal(document.getElementById('loadingModal'));
    modal.show();
}

// Hide loading modal
function hideLoading() {
    const modal = bootstrap.Modal.getInstance(document.getElementById('loadingModal'));
    if (modal) modal.hide();
}

// Show alert
function showAlert(message, type = 'info') {
    const alertHTML = `
        <div class="alert alert-${type} alert-dismissible fade show" role="alert">
            <strong>${type.toUpperCase()}:</strong> ${message}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    `;
    document.getElementById('alertContainer').innerHTML = alertHTML;
}

// Refresh VM status
async function refreshStatus() {
    try {
        const response = await fetch('/api/vms');
        const data = await response.json();
        console.log('VM Status:', data);
        // Reload page to show updated status
        location.reload();
    } catch (error) {
        showAlert(`Error refreshing status: ${error.message}`, 'danger');
    }
}

// Start VM
async function startVM(vmName) {
    if (confirm(`Start ${vmName}?`)) {
        showLoading(`Starting ${vmName}...`);
        try {
            const response = await fetch(`/vm/${vmName}/start`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' }
            });
            const data = await response.json();
            
            hideLoading();
            if (data.success) {
                showAlert(`${vmName} is starting...`, 'success');
                setTimeout(() => location.reload(), 2000);
            } else {
                showAlert(`Failed to start ${vmName}: ${data.error}`, 'danger');
            }
        } catch (error) {
            hideLoading();
            showAlert(`Error: ${error.message}`, 'danger');
        }
    }
}

// Stop VM (graceful)
async function stopVM(vmName) {
    if (confirm(`Stop ${vmName}?`)) {
        showLoading(`Stopping ${vmName}...`);
        try {
            const response = await fetch(`/vm/${vmName}/stop`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' }
            });
            const data = await response.json();
            
            hideLoading();
            if (data.success) {
                showAlert(`${vmName} is shutting down...`, 'success');
                setTimeout(() => location.reload(), 2000);
            } else {
                showAlert(`Failed to stop ${vmName}: ${data.error}`, 'danger');
            }
        } catch (error) {
            hideLoading();
            showAlert(`Error: ${error.message}`, 'danger');
        }
    }
}

// Kill VM (forced)
async function killVM(vmName) {
    if (confirm(`FORCE STOP ${vmName}? This is not graceful!`)) {
        showLoading(`Force stopping ${vmName}...`);
        try {
            const response = await fetch(`/vm/${vmName}/kill`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' }
            });
            const data = await response.json();
            
            hideLoading();
            if (data.success) {
                showAlert(`${vmName} force stopped`, 'warning');
                setTimeout(() => location.reload(), 1000);
            } else {
                showAlert(`Failed to force stop ${vmName}: ${data.error}`, 'danger');
            }
        } catch (error) {
            hideLoading();
            showAlert(`Error: ${error.message}`, 'danger');
        }
    }
}

// Launch attack
async function launchAttack() {
    if (!confirm('Launch MS17-010 attack? This will exploit Windows10 from Kali.')) {
        return;
    }
    
    showLoading('Launching attack...');
    document.getElementById('attackBtn').disabled = true;
    
    try {
        const response = await fetch('/lab/attack', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' }
        });
        const data = await response.json();
        
        hideLoading();
        
        if (data.status === 'success') {
            showAlert('Attack completed! Check logs.', 'success');
            // Redirect to logs after 2 seconds
            setTimeout(() => window.location.href = '/log', 2000);
        } else {
            showAlert(`Attack failed: ${data.message || data.error}`, 'danger');
            document.getElementById('attackBtn').disabled = false;
        }
    } catch (error) {
        hideLoading();
        showAlert(`Error: ${error.message}`, 'danger');
        document.getElementById('attackBtn').disabled = false;
    }
}

// Auto-refresh every 10 seconds
setInterval(() => {
    console.log('Auto-refreshing status...');
    refreshStatus();
}, 10000);
</script>
{% endblock %}
```

### 3.4 Create `templates/log_viewer.html`

```html
{% extends "base.html" %}

{% block title %}Attack Logs - Mini-LabKeeper{% endblock %}

{% block content %}
<div class="container-lg">
    <div class="row mb-4">
        <div class="col-md-8">
            <h1 style="color: white;">
                <i class="bi bi-file-text"></i> Attack Transcript
            </h1>
        </div>
        <div class="col-md-4 text-end">
            <button class="btn btn-light" onclick="location.reload()">
                <i class="bi bi-arrow-clockwise"></i> Refresh
            </button>
            <button class="btn btn-light" onclick="downloadLog()">
                <i class="bi bi-download"></i> Download
            </button>
        </div>
    </div>
    
    <div class="card">
        <div class="card-header bg-dark text-white">
            <h6 class="mb-0">{{ log_file }}</h6>
        </div>
        <div class="card-body">
            <pre style="background: #f8f9fa; padding: 1rem; border-radius: 5px; max-height: 600px; overflow-y: auto; font-size: 0.85rem;">{{ log_content }}</pre>
        </div>
    </div>
    
    <div class="mt-4">
        <a href="/" class="btn btn-primary">
            <i class="bi bi-arrow-left"></i> Back to Dashboard
        </a>
    </div>
</div>

<script>
function downloadLog() {
    const element = document.createElement('a');
    element.setAttribute('href', 'data:text/plain;charset=utf-8,' + encodeURIComponent(`{{ log_content }}`));
    element.setAttribute('download', 'attack_transcript.txt');
    element.style.display = 'none';
    document.body.appendChild(element);
    element.click();
    document.body.removeChild(element);
}
</script>
{% endblock %}
```

---

## Part 4: Environment Configuration

### 4.1 Create `.env` File

```bash
# Flask Configuration
FLASK_ENV=development
FLASK_DEBUG=True
SECRET_KEY=your-secret-key-here-change-in-production

# VirtualBox
VBOXMANAGE=C:\Program Files\Oracle\VirtualBox\VBoxManage.exe

# Logging
LOG_LEVEL=INFO
```

### 4.2 Create `.gitignore`

```
__pycache__/
*.py[cod]
*$py.class
*.so
.env
venv/
logs/*.txt
*.log
.DS_Store
```

---

## Part 5: Running the Flask App

### 5.1 Start Flask Development Server

**PowerShell (Windows):**

```powershell
cd "D:\Semestre 2\stage\mini-labkeeper"
.\venv\Scripts\Activate.ps1
python app.py
```

**Linux/WSL:**

```bash
cd ~/mini-labkeeper
source venv/bin/activate
python app.py
```

### 5.2 Output (Expected)

```
 * Running on http://127.0.0.1:5000 (Press CTRL+C to quit)
 * Restarting with reloader
 * Debugger is active!
 * Debugger PIN: 123-456-789
```

### 5.3 Access Dashboard

Open browser and go to:

```
http://localhost:5000
```

---

## Part 6: Features & Testing

### 6.1 Dashboard Features

| Feature | Function |
|---------|----------|
| **VM Status Cards** | Real-time status (Running/Stopped/Error) |
| **Start Button** | Boot VM in headless mode |
| **Stop Button** | Graceful shutdown (ACPI) |
| **Kill Button** | Force power off |
| **Refresh Button** | Update all VM statuses |
| **Attack Button** | Trigger MS17-010 exploitation |
| **Logs Link** | View attack transcripts |

### 6.2 Test Manual Steps

1. **Open Dashboard**
   ```
   http://localhost:5000
   ```

2. **Check VM Status**
   - All VMs should show "STOPPED"
   - Verify IP addresses are correct

3. **Start Windows10**
   - Click "Start" button on Windows10 card
   - Wait 5-10 seconds for VM to boot
   - Status should change to "RUNNING"

4. **Start Kali**
   - Click "Start" on Kali card
   - Wait for Kali to boot

5. **Launch Attack**
   - Click "Launch Attack" button
   - Watch for success/error message
   - Check "/log" for transcript

6. **View Logs**
   - Click "Logs" in navbar
   - Download attack transcript if needed

---

## Part 7: File Structure

Your project should now look like:

```
mini-labkeeper/
├── app.py                          ← Flask application
├── requirements.txt                ← Python dependencies
├── .env                            ← Environment variables
├── .gitignore
│
├── templates/                      ← HTML templates
│   ├── base.html                   ← Base template with Bootstrap
│   ├── dashboard.html              ← Main dashboard
│   ├── log_viewer.html             ← Log viewer
│   └── error.html                  ← Error page
│
├── static/                         ← CSS/JS (optional)
│   ├── css/
│   │   └── style.css
│   └── js/
│       └── dashboard.js
│
├── scripts/
│   ├── create_vms.ps1
│   ├── run_attack.sh
│   └── automated_attack.sh
│
├── logs/
│   ├── flask_app.log
│   └── first_attack.txt
│
├── msf/
│   └── ms17_010.rc
│
├── docs/
│   ├── WEEK1_VBOX_SETUP.md
│   ├── WEEK2_VM_CREATION.md
│   ├── WEEK3_NETWORK_EXPLOITATION.md
│   └── WEEK3_SSH_SETUP.md
│
├── venv/                           ← Python virtual environment
├── README.md
└── WEEK1_SUMMARY.md
```

---

## Deliverables Checklist

- [ ] `app.py` created with all routes
- [ ] `requirements.txt` with Flask dependencies
- [ ] `templates/base.html` with Bootstrap 5
- [ ] `templates/dashboard.html` with VM cards and controls
- [ ] `templates/log_viewer.html` for attack logs
- [ ] `.env` configuration file
- [ ] Flask app running on `localhost:5000`
- [ ] **Screenshot 1**: Dashboard with all 3 VMs stopped
- [ ] **Screenshot 2**: Dashboard with VMs running
- [ ] **Screenshot 3**: Attack logs displayed
- [ ] All routes tested (Start/Stop/Attack)

---

## Troubleshooting

### Flask Won't Start

```
ModuleNotFoundError: No module named 'flask'
```

**Solution:** Activate venv and reinstall requirements
```bash
pip install -r requirements.txt
```

### VBoxManage Command Not Found

Edit `.env`:
```
VBOXMANAGE=/mnt/c/Program Files/Oracle/VirtualBox/VBoxManage.exe  # WSL
# or
VBOXMANAGE=C:\Program Files\Oracle\VirtualBox\VBoxManage.exe      # Windows
```

### Port 5000 Already in Use

```bash
# Find and kill process using port 5000
# Windows PowerShell
Get-Process | Where-Object { $_.ports -eq 5000 } | Stop-Process -Force

# Linux
lsof -i :5000 | grep LISTEN | awk '{print $2}' | xargs kill -9
```

---

## Next Steps

→ Week 5: Integration & Automation
- Integrate `run_attack.sh` with Flask
- Add SSH authentication to Kali
- Implement log streaming
- Advanced UI features

See [WEEK3_SSH_SETUP.md](WEEK3_SSH_SETUP.md) for SSH configuration needed for fully automated attacks.
