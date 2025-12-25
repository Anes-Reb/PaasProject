from flask import Flask, request, jsonify
import subprocess
import json
import os
import uuid
import threading
import time
from flask_cors import CORS

app = Flask(__name__)
CORS(app)

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
LOG_DIR = os.path.join(BASE_DIR, "logs")
SUMMARY_DIR = os.path.join(BASE_DIR, "summaries")
TF_DIR = os.path.abspath(os.path.join(BASE_DIR, "..", "terraform"))

os.makedirs(LOG_DIR, exist_ok=True)
os.makedirs(SUMMARY_DIR, exist_ok=True)

def run_terraform(task_id, vm_type, framework, git_url):
    """Runs Terraform in a background thread"""

    log_path = os.path.join(LOG_DIR, f"{task_id}.txt")
    tfvars_path = os.path.join(TF_DIR, f"vars_{task_id}.tfvars.json")

    # Create log file
    with open(log_path, "w") as log:
        log.write("Starting deployment...\n")

    # Write TF variables (INCLUDING CREDENTIALS)
    tfvars = {
        "vm_type": vm_type,
        "framework": framework,
        "git_url": git_url,
        
        # ---------------------------
        # MUST BE PASSED TO TERRAFORM
        # ---------------------------
        "pm_api_url": "https://192.168.32.129:8006/api2/json",
        "pm_api_token_id": "terraform@pve!tf",
        "pm_api_token_secret": "7287c70a-7c6a-4453-9238-63ea761f3586",
        "pm_node": "anesreb"
    }

    with open(tfvars_path, "w") as f:
        json.dump(tfvars, f, indent=2)

    # Terraform init
    with open(log_path, "a") as log:
        log.write("Running terraform init...\n")
        init_result = subprocess.run(
            ["terraform", "init"],
            cwd=TF_DIR,
            stdout=log,
            stderr=log
        )

    if init_result.returncode != 0:
        with open(log_path, "a") as log:
            log.write("\nERROR: terraform init failed\n")
        return

    # Terraform apply
    with open(log_path, "a") as log:
        log.write("Running terraform apply...\n")
        apply_result = subprocess.run(
            ["terraform", "apply", "-auto-approve", "no-color" f"-var-file=vars_{task_id}.tfvars.json"],
            cwd=TF_DIR,
            stdout=log,
            stderr=log
        )

    if apply_result.returncode != 0:
        with open(log_path, "a") as log:
            log.write("\nERROR: terraform apply failed\n")
        return

    # Write summary
    summary = {
        "task_id": task_id,
        "vm_type": vm_type,
        "framework": framework,
        "git_url": git_url,
        "timestamp": time.ctime()
    }

    with open(os.path.join(SUMMARY_DIR, f"{task_id}.json"), "w") as f:
        json.dump(summary, f, indent=2)

    with open(log_path, "a") as log:
        log.write("\nDeployment completed!\n")

@app.post("/deploy")
def deploy():
    data = request.json

    vm_type = data.get("type")
    framework = data.get("framework")
    git_url = data.get("git")

    task_id = str(uuid.uuid4())[:8]

    threading.Thread(
        target=run_terraform,
        args=(task_id, vm_type, framework, git_url),
        daemon=True
    ).start()

    return jsonify({"task_id": task_id, "status": "started"})

@app.get("/status/<task_id>")
def status(task_id):
    log_file = os.path.join(LOG_DIR, f"{task_id}.txt")

    if not os.path.exists(log_file):
        return jsonify({"error": "Unknown task ID"}), 404

    with open(log_file, "r") as f:
        content = f.read()

    return jsonify({"task_id": task_id, "log": content})

@app.get("/summary/<task_id>")
def summary(task_id):
    summary_file = os.path.join(SUMMARY_DIR, f"{task_id}.json")

    if not os.path.exists(summary_file):
        return jsonify({"error": "No summary found"}), 404

    with open(summary_file, "r") as f:
        data = json.load(f)

    return jsonify(data)

app.run(host="0.0.0.0", port=5000)
    