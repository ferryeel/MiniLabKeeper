"""
Mini-LabKeeper: Flask Dashboard for Virtual Lab & Exploit Automation
Author: Feriel
Date: 2026-03-26

This application provides a web dashboard to:
1. Manage virtual machines (Windows10, Kali, Android) via VirtualBox
2. Orchestrate MS17-010 (EternalBlue) exploitation through Metasploit
3. Log and display attack results in real-time
"""

from flask import Flask, render_template, jsonify, request
from datetime import datetime
import json
import os
import subprocess
import logging
import sys

# Initialize Flask app
app = Flask(__name__, template_folder='templates')

# Configure logging
logging.basicConfig(
    level=logging.DEBUG,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.StreamHandler(sys.stdout),
        logging.FileHandler('logs/flask_app.log')
    ]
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
    """
    Déclenche l'exploitation automatique de MS17-010 via le script d'attaque.
    
    Workflow:
    1. Vérifier la disponibilité du script d'attaque
    2. Exécuter 'scripts/run_attack.sh' en subprocess
    3. Capturer stdout/stderr
    4. Sauvegarder dans 'logs/latest.txt'
    5. Mettre à jour 'status.json' avec les résultats
    
    Returns:
        JSON: {
            'success': bool,
            'message': str,
            'return_code': int,
            'duration': float,
            'log_file': str
        }
    """
    try:
        logger.info("=" * 50)
        logger.info("Début de la séquence d'attaque MS17-010")
        logger.info("=" * 50)
        
        # Étape 1: Vérifier que le script d'attaque existe
        os.makedirs(LOGS_DIR, exist_ok=True)
        
        if not os.path.exists('scripts/run_attack.sh'):
            error_msg = 'Script d\'attaque non trouvé: scripts/run_attack.sh'
            logger.error(error_msg)
            return jsonify({'error': error_msg}), 404
        
        logger.debug("Script d'attaque trouvé: scripts/run_attack.sh")
        
        # Étape 2: Vérifier les permissions du script
        import stat
        script_mode = stat.S_IMODE(os.stat('scripts/run_attack.sh').st_mode)
        is_executable = bool(script_mode & stat.S_IXUSR)
        logger.debug(f"Permissions du script: {oct(script_mode)} (exécutable: {is_executable})")
        
        # Étape 3: Exécuter le script d'attaque
        logger.info("Lancement du script d'attaque en subprocess...")
        start_time = datetime.utcnow()
        
        try:
            result = subprocess.run(
                ['bash', 'scripts/run_attack.sh'],
                capture_output=True,
                text=True,
                timeout=300  # 5 minutes max
            )
        except FileNotFoundError:
            error_msg = 'Bash n\'est pas disponible. Sur Windows, utiliser WSL ou Git Bash.'
            logger.error(error_msg)
            return jsonify({'error': error_msg}), 500
        
        end_time = datetime.utcnow()
        duration = (end_time - start_time).total_seconds()
        
        logger.info(f"Script d'attaque terminé en {duration:.2f}s (code: {result.returncode})")
        
        # Étape 4: Sauvegarder la sortie dans le fichier de log
        log_file = os.path.join(LOGS_DIR, 'latest.txt')
        log_content = f"""{'=' * 50}
MS17-010 EternalBlue - Detailed Attack Log
{'=' * 50}

Start Time: {start_time.isoformat()}
End Time: {end_time.isoformat()}
Total Duration: {duration:.2f} seconds
Return Code: {result.returncode}
Status: {'SUCCESS ✓' if result.returncode == 0 else 'FAILED ✗'}

{'=' * 50}
--- STDOUT / Attack Output ---
{'=' * 50}
{result.stdout if result.stdout else '(No output)'}

{'=' * 50}
--- STDERR / Error Messages ---
{'=' * 50}
{result.stderr if result.stderr else '(No errors)'}

{'=' * 50}
End of Log
{'=' * 50}
"""
        
        try:
            with open(log_file, 'w') as f:
                f.write(log_content)
            logger.debug(f"Log sauvegardé dans: {log_file}")
        except IOError as e:
            logger.error(f"Erreur lors de la sauvegarde du log: {e}")
        
        # Étape 5: Mettre à jour status.json avec les résultats de l'attaque
        logger.info("Mise à jour du fichier de statut...")
        status = load_status()
        status['last_attack'] = {
            'date': start_time.isoformat(),
            'success': result.returncode == 0,
            'duration': duration,
            'script_exit_code': result.returncode
        }
        save_status(status)
        logger.debug(f"Status.json mis à jour: success={status['last_attack']['success']}")
        
        # Étape 6: Retourner la réponse JSON
        logger.info("=" * 50)
        logger.info("Attaque terminée")
        logger.info(f"Résultat: {'SUCCÈS' if result.returncode == 0 else 'ÉCHEC'}")
        logger.info("=" * 50)
        
        return jsonify({
            'success': result.returncode == 0,
            'message': 'Attaque terminée avec succès',
            'return_code': result.returncode,
            'duration': duration,
            'log_file': log_file,
            'timestamp': start_time.isoformat()
        }), 200
        
    except subprocess.TimeoutExpired:
        logger.error("ERREUR: Le script d'attaque a dépassé le délai d'attente (5 minutes)")
        return jsonify({
            'error': 'L\'attaque a dépassé le délai maximum (5 minutes).',
            'hint': 'Assurez-vous que les VMs sont disponibles et Metasploit installé.'
        }), 500
        
    except ValueError as e:
        logger.error(f"ERREUR de paramètre: {e}")
        return jsonify({'error': f'Erreur de paramètre: {str(e)}'}), 400
        
    except Exception as e:
        logger.exception(f"ERREUR inattendue lors de l'attaque: {e}")
        return jsonify({
            'error': str(e),
            'type': type(e).__name__
        }), 500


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
