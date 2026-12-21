
#!/usr/bin/env bash

# ==========================================
# NEXORA TECHNOLOGIES
# AUTOMATED SERVER SETUP
# Ubuntu 24.04
# ==========================================

set -Eeuo pipefail

COMPANY_USER="nexora"
COMPANY_GROUP="nexora"

APP_DIR="/opt/nexora"
APP_SOURCE="$APP_DIR/app"

VENV="$APP_DIR/venv"

CONFIG_DIR="/etc/nexora"
CONFIG_FILE="$CONFIG_DIR/nexora.env"

SYSTEMD_FILE="/etc/systemd/system/nexora.service"

NGINX_AVAILABLE="/etc/nginx/sites-available/nexora"
NGINX_ENABLED="/etc/nginx/sites-enabled/nexora"

MONITOR_LOG="/var/log/nexora"

# Find project root relative to this script
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

# ==========================================
# LOGGING
# ==========================================

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

# ==========================================
# ROOT PRIVILEGE CHECK
# ==========================================

if [[ "$EUID" -ne 0 ]]; then
    log "Administrative privileges are required."
    exec sudo bash "$0" "$@"
fi

log "Starting Nexora Technologies setup..."

# ==========================================
# CHECK REQUIRED PROJECT FILES
# ==========================================

for file in \
    "$PROJECT_ROOT/app/app.py" \
    "$PROJECT_ROOT/requirements.txt" \
    "$PROJECT_ROOT/config/nexora.env.example" \
    "$PROJECT_ROOT/scripts/monitor.sh" \
    "$PROJECT_ROOT/deploy/nexora.service" \
    "$PROJECT_ROOT/deploy/nginx-nexora"
do
    [[ -f "$file" ]] || fail "Required project file missing: $file"
done

# ==========================================
# INSTALL SYSTEM PACKAGES
# ==========================================

export DEBIAN_FRONTEND=noninteractive

log "Updating Ubuntu package information..."

apt-get update

log "Installing required packages..."

apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    nginx \
    git \
    curl \
    ufw \
    openssh-server \
    dnsutils \
    iputils-ping \
    procps \
    sysstat

# ==========================================
# CREATE SERVICE GROUP
# ==========================================

if ! getent group "$COMPANY_GROUP" >/dev/null; then

    log "Creating Nexora system group..."

    groupadd --system "$COMPANY_GROUP"

else

    log "Nexora group already exists."

fi

# ==========================================
# CREATE SERVICE USER
# ==========================================

if ! id "$COMPANY_USER" >/dev/null 2>&1; then

    log "Creating Nexora service user..."

    useradd \
        --system \
        --gid "$COMPANY_GROUP" \
        --home-dir /nonexistent \
        --shell /usr/sbin/nologin \
        "$COMPANY_USER"

else

    log "Nexora service user already exists."

fi

# ==========================================
# CREATE DIRECTORIES
# ==========================================

log "Creating application directories..."

install -d -o root -g "$COMPANY_GROUP" -m 750 "$APP_DIR"

install -d -o root -g "$COMPANY_GROUP" -m 750 "$APP_SOURCE"

install -d -o root -g "$COMPANY_GROUP" -m 750 "$APP_DIR/scripts"

install -d -o "$COMPANY_USER" -g "$COMPANY_GROUP" -m 750 "$APP_DIR/logs"

install -d -o root -g "$COMPANY_GROUP" -m 750 "$CONFIG_DIR"

install -d -o "$COMPANY_USER" -g "$COMPANY_GROUP" -m 750 "$MONITOR_LOG"

# ==========================================
# COPY APPLICATION SOURCE
# ==========================================

log "Deploying application source code..."

cp -a "$PROJECT_ROOT/app/." "$APP_SOURCE/"

find "$APP_SOURCE" -type d -exec chmod 750 {} +
find "$APP_SOURCE" -type f -exec chmod 640 {} +

chown -R root:"$COMPANY_GROUP" "$APP_SOURCE"

install -o root -g "$COMPANY_GROUP" -m 640 \
    "$PROJECT_ROOT/requirements.txt" \
    "$APP_DIR/requirements.txt"

# ==========================================
# COPY MONITORING SCRIPT
# ==========================================

log "Installing monitoring script..."

install -o root -g "$COMPANY_GROUP" -m 750 \
    "$PROJECT_ROOT/scripts/monitor.sh" \
    "$APP_DIR/scripts/monitor.sh"

# ==========================================
# CREATE PYTHON VIRTUAL ENVIRONMENT
# ==========================================

log "Preparing Python virtual environment..."

if [[ ! -x "$VENV/bin/python" ]]; then

    python3 -m venv "$VENV"

fi

log "Installing Python dependencies..."

"$VENV/bin/python" -m pip install --upgrade pip

"$VENV/bin/pip" install -r "$APP_DIR/requirements.txt"

chown -R root:"$COMPANY_GROUP" "$VENV"

chmod -R g+rX,o-rwx "$VENV"

# ==========================================
# CONFIGURE ENVIRONMENT VARIABLES
# ==========================================

log "Preparing production configuration..."

if [[ ! -f "$CONFIG_FILE" ]]; then

    python3 - "$PROJECT_ROOT/config/nexora.env.example" "$CONFIG_FILE" <<'PY'
from pathlib import Path
import secrets
import sys

source = Path(sys.argv[1])
destination = Path(sys.argv[2])

lines = source.read_text().splitlines()

new_key = secrets.token_hex(32)
found = False

for index, line in enumerate(lines):

    if line.startswith("SECRET_KEY="):

        lines[index] = f'SECRET_KEY="{new_key}"'
        found = True

if not found:

    lines.append(f'SECRET_KEY="{new_key}"')

destination.write_text("\n".join(lines) + "\n")
PY

    log "Generated a new production secret key."

else

    log "Existing production configuration preserved."

fi

chown root:"$COMPANY_GROUP" "$CONFIG_FILE"
chmod 640 "$CONFIG_FILE"

# ==========================================
# INSTALL SYSTEMD SERVICE
# ==========================================

log "Installing Nexora systemd service..."

install -o root -g root -m 644 \
    "$PROJECT_ROOT/deploy/nexora.service" \
    "$SYSTEMD_FILE"

systemctl daemon-reload

systemctl enable nexora

# ==========================================
# INSTALL NGINX CONFIGURATION
# ==========================================

log "Configuring Nginx reverse proxy..."

install -o root -g root -m 644 \
    "$PROJECT_ROOT/deploy/nginx-nexora" \
    "$NGINX_AVAILABLE"

ln -sfn "$NGINX_AVAILABLE" "$NGINX_ENABLED"

rm -f /etc/nginx/sites-enabled/default

nginx -t

# ==========================================
# CONFIGURE SSH SERVICE
# ==========================================

log "Enabling SSH service..."

systemctl enable --now ssh

# ==========================================
# CONFIGURE FIREWALL
# ==========================================

log "Configuring UFW firewall..."

ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp

ufw default deny incoming
ufw default allow outgoing

if ufw status | grep -q "Status: inactive"; then

    log "Enabling UFW firewall..."

    ufw --force enable

else

    log "UFW firewall is already active."

fi

# ==========================================
# START APPLICATION
# ==========================================

log "Starting Nexora application..."

systemctl enable --now nexora

# ==========================================
# START NGINX
# ==========================================

log "Starting Nginx..."

systemctl enable --now nginx

systemctl restart nginx

# ==========================================
# VERIFY SERVICES
# ==========================================

log "Checking application service..."

if ! systemctl is-active --quiet nexora; then

    journalctl -u nexora -n 30 --no-pager

    fail "Nexora application failed to start."

fi

if ! systemctl is-active --quiet nginx; then

    fail "Nginx failed to start."

fi

# ==========================================
# HEALTH CHECK
# ==========================================

log "Testing Nexora health endpoint..."

HEALTHY=0

for attempt in {1..10}; do

    if curl -fsS --max-time 3 \
        http://127.0.0.1/health >/dev/null 2>&1; then

        HEALTHY=1
        break

    fi

    sleep 2

done

if [[ "$HEALTHY" -ne 1 ]]; then

    journalctl -u nexora -n 30 --no-pager

    fail "Application health check failed."

fi

# ==========================================
# SETUP COMPLETE
# ==========================================

log "=========================================="
log "NEXORA SETUP COMPLETED SUCCESSFULLY"
log "=========================================="

log "Application: Nexora Technologies"
log "Application directory: $APP_DIR"
log "Monitoring script: $APP_DIR/scripts/monitor.sh"
log "Health endpoint: http://127.0.0.1/health"

log "Nexora service: $(systemctl is-active nexora)"
log "Nginx service: $(systemctl is-active nginx)"

log "Setup completed successfully."

#!/usr/bin/env bash

# ==========================================
# NEXORA TECHNOLOGIES
# AUTOMATED SERVER SETUP
# Ubuntu 24.04
# ==========================================

set -Eeuo pipefail

COMPANY_USER="nexora"
COMPANY_GROUP="nexora"

APP_DIR="/opt/nexora"
APP_SOURCE="$APP_DIR/app"
VENV="$APP_DIR/venv"

CONFIG_DIR="/etc/nexora"
CONFIG_FILE="$CONFIG_DIR/nexora.env"

SYSTEMD_FILE="/etc/systemd/system/nexora.service"

NGINX_AVAILABLE="/etc/nginx/sites-available/nexora"
NGINX_ENABLED="/etc/nginx/sites-enabled/nexora"

MONITOR_LOG="/var/log/nexora"

# Find the project directory automatically
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"


# ==========================================
# LOGGING
# ==========================================

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}


# ==========================================
# ADMINISTRATIVE PRIVILEGES
# ==========================================

if [[ "$EUID" -ne 0 ]]; then
    log "Administrative privileges required."
    exec sudo bash "$0" "$@"
fi

log "Starting Nexora Technologies setup..."


# ==========================================
# CHECK PROJECT FILES
# ==========================================

for file in \
    "$PROJECT_ROOT/app/app.py" \
    "$PROJECT_ROOT/requirements.txt" \
    "$PROJECT_ROOT/config/nexora.env.example" \
    "$PROJECT_ROOT/scripts/monitor.sh" \
    "$PROJECT_ROOT/deploy/nexora.service" \
    "$PROJECT_ROOT/deploy/nginx-nexora"
do
    [[ -f "$file" ]] || fail "Missing project file: $file"
done


# ==========================================
# INSTALL UBUNTU PACKAGES
# ==========================================

export DEBIAN_FRONTEND=noninteractive

log "Updating Ubuntu package information..."

apt-get update

log "Installing required packages..."

apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    nginx \
    git \
    curl \
    ufw \
    openssh-server \
    dnsutils \
    iputils-ping \
    procps \
    sysstat \
    cron


# ==========================================
# CREATE SERVICE GROUP
# ==========================================

if ! getent group "$COMPANY_GROUP" >/dev/null; then

    log "Creating Nexora service group..."

    groupadd --system "$COMPANY_GROUP"

else

    log "Nexora group already exists."

fi


# ==========================================
# CREATE SERVICE USER
# ==========================================

if ! id "$COMPANY_USER" >/dev/null 2>&1; then

    log "Creating Nexora service user..."

    useradd \
        --system \
        --gid "$COMPANY_GROUP" \
        --home-dir /nonexistent \
        --shell /usr/sbin/nologin \
        "$COMPANY_USER"

else

    log "Nexora service user already exists."

fi


# ==========================================
# CREATE APPLICATION DIRECTORIES
# ==========================================

log "Creating Nexora directories..."

install -d -o root -g "$COMPANY_GROUP" -m 750 \
    "$APP_DIR" "$APP_SOURCE" "$APP_DIR/scripts"

install -d -o "$COMPANY_USER" -g "$COMPANY_GROUP" -m 750 \
    "$APP_DIR/logs" "$MONITOR_LOG"

install -d -o root -g "$COMPANY_GROUP" -m 750 \
    "$CONFIG_DIR"


# ==========================================
# COPY APPLICATION SOURCE
# ==========================================

log "Deploying Nexora application files..."

cp -a "$PROJECT_ROOT/app/." "$APP_SOURCE/"

chown -R root:"$COMPANY_GROUP" "$APP_SOURCE"

find "$APP_SOURCE" -type d -exec chmod 750 {} +
find "$APP_SOURCE" -type f -exec chmod 640 {} +

install -o root -g "$COMPANY_GROUP" -m 640 \
    "$PROJECT_ROOT/requirements.txt" \
    "$APP_DIR/requirements.txt"


# ==========================================
# INSTALL MONITORING SCRIPT
# ==========================================

log "Installing monitoring script..."

install -o root -g "$COMPANY_GROUP" -m 750 \
    "$PROJECT_ROOT/scripts/monitor.sh" \
    "$APP_DIR/scripts/monitor.sh"


# ==========================================
# PYTHON VIRTUAL ENVIRONMENT
# ==========================================

log "Preparing Python virtual environment..."

if [[ ! -x "$VENV/bin/python" ]]; then

    python3 -m venv "$VENV"

fi

log "Installing Python dependencies..."

"$VENV/bin/python" -m pip install --upgrade pip

"$VENV/bin/pip" install -r "$APP_DIR/requirements.txt"

chown -R root:"$COMPANY_GROUP" "$VENV"

chmod -R g+rX,o-rwx "$VENV"


# ==========================================
# PRODUCTION ENVIRONMENT CONFIGURATION
# ==========================================

log "Preparing production environment..."

if [[ ! -f "$CONFIG_FILE" ]]; then

    python3 - "$PROJECT_ROOT/config/nexora.env.example" "$CONFIG_FILE" <<'PY'
from pathlib import Path
import secrets
import sys

source = Path(sys.argv[1])
destination = Path(sys.argv[2])

lines = source.read_text().splitlines()

new_key = secrets.token_hex(32)
found = False

for index, line in enumerate(lines):

    if line.startswith("SECRET_KEY="):
        lines[index] = f'SECRET_KEY="{new_key}"'
        found = True

if not found:
    lines.append(f'SECRET_KEY="{new_key}"')

destination.write_text("\n".join(lines) + "\n")
PY

    log "New production secret generated."

else

    log "Existing production configuration preserved."

fi

chown root:"$COMPANY_GROUP" "$CONFIG_FILE"
chmod 640 "$CONFIG_FILE"


# ==========================================
# INSTALL SYSTEMD SERVICE
# ==========================================

log "Installing systemd service..."

install -o root -g root -m 644 \
    "$PROJECT_ROOT/deploy/nexora.service" \
    "$SYSTEMD_FILE"

systemctl daemon-reload

systemctl enable nexora


# ==========================================
# CONFIGURE NGINX
# ==========================================

log "Installing Nginx configuration..."

install -o root -g root -m 644 \
    "$PROJECT_ROOT/deploy/nginx-nexora" \
    "$NGINX_AVAILABLE"

ln -sfn "$NGINX_AVAILABLE" "$NGINX_ENABLED"

rm -f /etc/nginx/sites-enabled/default

nginx -t


# ==========================================
# ENABLE SSH
# ==========================================

log "Enabling SSH service..."

systemctl enable --now ssh


# ==========================================
# CONFIGURE FIREWALL
# ==========================================

log "Configuring firewall..."

ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp

ufw default deny incoming
ufw default allow outgoing

ufw --force enable


# ==========================================
# ENABLE CRON
# ==========================================

log "Enabling cron service..."

systemctl enable --now cron

# Preserve unrelated root cron jobs.
# Replace only the Nexora monitoring entry.

CURRENT_CRON="$(crontab -l 2>/dev/null || true)"

FILTERED_CRON="$(
    printf '%s\n' "$CURRENT_CRON" |
    grep -vF '/opt/nexora/scripts/monitor.sh' || true
)"

CRON_LINE='*/5 * * * * runuser -u nexora -- /opt/nexora/scripts/monitor.sh >/dev/null 2>&1'

{
    printf '%s\n' "$FILTERED_CRON"
    printf '%s\n' "$CRON_LINE"
} | crontab -


# ==========================================
# START NEXORA APPLICATION
# ==========================================

log "Starting Nexora application..."

systemctl restart nexora


# ==========================================
# START NGINX
# ==========================================

log "Starting Nginx..."

systemctl enable --now nginx

systemctl restart nginx


# ==========================================
# VERIFY SERVICES
# ==========================================

log "Verifying Nexora service..."

if ! systemctl is-active --quiet nexora; then

    journalctl -u nexora -n 30 --no-pager

    fail "Nexora application failed to start."

fi

if ! systemctl is-active --quiet nginx; then

    fail "Nginx failed to start."

fi


# ==========================================
# APPLICATION HEALTH CHECK
# ==========================================

log "Testing application health..."

HEALTHY=0

for attempt in {1..10}; do

    if curl -fsS --max-time 3 \
        http://127.0.0.1/health >/dev/null 2>&1; then

        HEALTHY=1
        break

    fi

    sleep 2

done

if [[ "$HEALTHY" -ne 1 ]]; then

    journalctl -u nexora -n 30 --no-pager

    fail "Application health check failed."

fi


# ==========================================
# FINAL SETUP REPORT
# ==========================================

log "=========================================="
log "NEXORA SETUP COMPLETED SUCCESSFULLY"
log "=========================================="

log "Application: Nexora Technologies"
log "Directory: $APP_DIR"
log "Monitoring: $APP_DIR/scripts/monitor.sh"
log "Health endpoint: http://127.0.0.1/health"

log "Nexora service: $(systemctl is-active nexora)"
log "Nginx service: $(systemctl is-active nginx)"
log "Cron service: $(systemctl is-active cron)"

log "Setup completed successfully."
