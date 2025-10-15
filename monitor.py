import os
import psutil
import subprocess
import socket
import requests
import time
from datetime import datetime

# --- CONFIG ---
interval = 10  # seconds between checks
website_url = "http://localhost"
processes_to_monitor = ["notepad.exe", "explorer.exe"]
services_to_monitor = [
    {"name": "W32Time", "display_name": "Windows Time"},
    {"name": "Spooler", "display_name": "Print Spooler"},
    {"name": "wuauserv", "display_name": "Windows Update Service"}
]
ports_to_monitor = [80, 443, 8080]
csv_file = "monitoring_history.csv"

# --- HELPERS ---
def timestamp():
    return datetime.now().strftime("%Y-%m-%d %H:%M:%S")

def log_to_terminal(msg):
    line = f"[{timestamp()}] {msg}"
    print(line, flush=True)
    return line

def log_to_csv(device, check_type, target, status):
    file_exists = os.path.exists(csv_file)
    with open(csv_file, "a") as f:
        if not file_exists:
            f.write("Timestamp,Device,Check Type,Target,Status\n")
        f.write(f"{datetime.now().isoformat()},{device},{check_type},{target},{status}\n")

def get_service_status(service_name):
    try:
        result = subprocess.run(
            ["sc", "query", service_name],
            capture_output=True,
            text=True
        )
        if "RUNNING" in result.stdout:
            return "Running"
        else:
            return "Stopped"
    except Exception:
        return "Unknown"

def restart_service(service_name, display_name=None):
    try:
        subprocess.run(["sc", "start", service_name], capture_output=True)
        time.sleep(2)
        status = get_service_status(service_name)
        return status
    except Exception as e:
        return f"Error: {e}"

def check_process(process_name):
    for proc in psutil.process_iter(['name']):
        if proc.info['name'] and proc.info['name'].lower() == process_name.lower():
            return True
    return False

def restart_process(process_name, path=None):
    if path:
        try:
            subprocess.Popen(path)
            time.sleep(2)
            return check_process(process_name)
        except Exception:
            return False
    return False

def check_port(port):
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.settimeout(2)
    try:
        return sock.connect_ex(("127.0.0.1", port)) == 0
    except Exception:
        return False
    finally:
        sock.close()

def check_website(url):
    try:
        r = requests.get(url, timeout=5)
        return r.status_code
    except Exception:
        return None

# --- MAIN MONITORING ---
def monitor():
    device_name = "NATGP"  # adjust if multiple devices later
    log_to_terminal("=== Starting Live Monitoring (Ctrl+C to stop) ===\n")
    while True:
        # --- Services ---
        for svc in services_to_monitor:
            status = get_service_status(svc["name"])
            log_to_terminal(f"Service {svc['display_name']}: {status}")
            log_to_csv(device_name, "SERVICE", svc["name"], status)
            if status != "Running":
                log_to_terminal(f"[ACTION] Attempting restart of {svc['display_name']}...")
                new_status = restart_service(svc["name"], svc['display_name'])
                log_to_terminal(f"[SUCCESS] Restarted {svc['display_name']}" if new_status=="Running" else f"[FAILURE] Could not restart {svc['display_name']}")
                log_to_csv(device_name, "SERVICE", svc["name"], new_status)

        # --- Processes ---
        for proc in processes_to_monitor:
            running = check_process(proc)
            status_str = "Running" if running else "Stopped"
            log_to_terminal(f"Process {proc}: {status_str}")
            log_to_csv(device_name, "PROCESS", proc, status_str)
            if not running:
                log_to_terminal(f"[ACTION] Attempting restart of {proc}...")
                if proc.lower() == "notepad.exe":
                    restarted = restart_process(proc, "C:\\Windows\\System32\\notepad.exe")
                elif proc.lower() == "explorer.exe":
                    restarted = restart_process(proc, "explorer.exe")
                else:
                    restarted = False
                log_to_terminal(f"[SUCCESS] Restarted {proc}" if restarted else f"[FAILURE] Could not restart {proc}")
                log_to_csv(device_name, "PROCESS", proc, "Running" if restarted else "Stopped")

        # --- Ports ---
        for port in ports_to_monitor:
            open_status = check_port(port)
            log_to_terminal(f"Port {port}: {'Open' if open_status else 'Closed [No automatic recovery]'}")
            log_to_csv(device_name, "PORT", str(port), "Open" if open_status else "Closed")

        # --- Website ---
        website_status = check_website(website_url)
        log_to_terminal(f"Website {website_url} Response: {website_status if website_status else 'No Response'}")
        log_to_csv(device_name, "CUSTOM", website_url, str(website_status if website_status else "No Response"))

        log_to_terminal("\n--- End of Check ---\n")
        time.sleep(interval)

if __name__ == "__main__":
    try:
        monitor()
    except KeyboardInterrupt:
        log_to_terminal("=== Monitoring stopped by user ===")
