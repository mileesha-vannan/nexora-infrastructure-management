import os
import platform
import time

from datetime import datetime, timezone
from pathlib import Path

import psutil

from dotenv import load_dotenv
from flask import Flask, jsonify, render_template


# ==========================================
# NEXORA TECHNOLOGIES - CONFIGURATION
# ==========================================

PROJECT_ROOT = Path(__file__).resolve().parents[1]

ENV_FILE = Path(
    os.getenv(
        "NEXORA_ENV_FILE",
        str(PROJECT_ROOT / "config" / "nexora.env")
    )
)

load_dotenv(ENV_FILE, override=False)


# ==========================================
# FLASK APPLICATION
# ==========================================

app = Flask(__name__)

app.config["SECRET_KEY"] = os.getenv(
    "SECRET_KEY",
    "development-only-change-this-key"
)


# ==========================================
# COMPANY INFORMATION
# ==========================================

COMPANY_NAME = os.getenv(
    "COMPANY_NAME",
    "Nexora Technologies"
)

COMPANY_TAGLINE = os.getenv(
    "COMPANY_TAGLINE",
    "Technology that moves business forward."
)

COMPANY_LOCATION = os.getenv(
    "COMPANY_LOCATION",
    "Mumbai, India"
)

COMPANY_EMAIL = os.getenv(
    "COMPANY_EMAIL",
    "hello@nexora.example"
)


@app.context_processor
def inject_company_information():

    return {
        "company_name": COMPANY_NAME,
        "company_tagline": COMPANY_TAGLINE,
        "company_location": COMPANY_LOCATION,
        "company_email": COMPANY_EMAIL
    }


# ==========================================
# WEBSITE ROUTES
# ==========================================

@app.route("/")
def home():

    return render_template("index.html")


@app.route("/about")
def about():

    return render_template("about.html")


@app.route("/services")
def services():

    return render_template("services.html")


@app.route("/infrastructure")
def infrastructure():

    return render_template("infrastructure.html")


@app.route("/contact")
def contact():

    return render_template("contact.html")


# ==========================================
# APPLICATION HEALTH CHECK
# ==========================================

@app.route("/health")
def health():

    return jsonify({
        "application": COMPANY_NAME,
        "status": "healthy",
        "timestamp": datetime.now(timezone.utc).isoformat()
    }), 200


# ==========================================
# SYSTEM MONITORING API
# ==========================================

@app.route("/api/system")
def system_information():

    memory = psutil.virtual_memory()

    disk = psutil.disk_usage("/")

    cpu_usage = psutil.cpu_percent(interval=0.2)

    uptime = int(time.time() - psutil.boot_time())

    # Resource monitoring thresholds
    cpu_threshold = float(os.getenv("CPU_THRESHOLD", "80"))

    memory_threshold = float(os.getenv("MEMORY_THRESHOLD", "80"))

    disk_threshold = float(os.getenv("DISK_THRESHOLD", "80"))

    # Identify resource warnings
    resource_warnings = []

    if cpu_usage >= cpu_threshold:
        resource_warnings.append("CPU usage is high")

    if memory.percent >= memory_threshold:
        resource_warnings.append("Memory usage is high")

    if disk.percent >= disk_threshold:
        resource_warnings.append("Disk usage is high")

    resource_status = (
        "warning" if resource_warnings else "healthy"
    )

    return jsonify({

        "cpu_percent": cpu_usage,

        "memory_percent": memory.percent,

        "disk_percent": disk.percent,

        "platform": platform.system(),

        "hostname": platform.node(),

        "python_version": platform.python_version(),

        "logical_cpu_count": psutil.cpu_count(logical=True),

        "uptime_seconds": uptime,

        "resource_status": resource_status,

        "resource_warnings": resource_warnings,

        "timestamp": datetime.now(
            timezone.utc
        ).isoformat()

    })


# ==========================================
# APPLICATION EXECUTION
# ==========================================

if __name__ == "__main__":

    host = os.getenv("APP_HOST", "127.0.0.1")

    port = int(os.getenv("APP_PORT", "5000"))

    debug = os.getenv(
        "FLASK_DEBUG",
        "false"
    ).lower() == "true"

    app.run(
        host=host,
        port=port,
        debug=debug
    )
