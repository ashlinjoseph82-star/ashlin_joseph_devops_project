#!/bin/bash
# setup.sh - reproduces the server setup on a fresh Ubuntu VM.
# Usage: sudo ./setup.sh   (run from the repo root)
set -euo pipefail
trap 'echo "ERROR: setup failed at line $LINENO" >&2' ERR

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_USER="webapp"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [SETUP] $1"; }

# --- Pre-checks ---
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: run as root: sudo ./setup.sh" >&2
    exit 1
fi
for f in app/app.py app/index.html config/app.env.example config/webapp.service \
         config/nginx-webapp.conf config/sshd-hardening.conf config/firewall.sh; do
    if [ ! -f "$REPO_DIR/$f" ]; then
        echo "ERROR: missing $f (run this from the cloned repo)" >&2
        exit 1
    fi
done

# --- 1. Packages ---
log "Installing packages"
apt-get update -y
apt-get install -y nginx python3 curl git ufw openssh-server dnsutils net-tools

# --- 2. Service user and directories ---
if id "$APP_USER" >/dev/null 2>&1; then
    log "User $APP_USER already exists"
else
    log "Creating user $APP_USER"
    useradd --system --home-dir /opt/webapp --shell /usr/sbin/nologin "$APP_USER"
fi
mkdir -p /opt/webapp /etc/webapp /var/log/webapp

# --- 3. Deploy the app ---
log "Deploying app to /opt/webapp"
cp "$REPO_DIR/app/app.py" "$REPO_DIR/app/index.html" /opt/webapp/
chown -R "$APP_USER:$APP_USER" /opt/webapp /var/log/webapp
chmod 750 /opt/webapp
chmod 640 /opt/webapp/app.py /opt/webapp/index.html

# --- 4. Config (do not overwrite an existing one) ---
if [ ! -f /etc/webapp/app.env ]; then
    log "Creating /etc/webapp/app.env"
    cp "$REPO_DIR/config/app.env.example" /etc/webapp/app.env
else
    log "/etc/webapp/app.env already exists, keeping it"
fi
chown root:"$APP_USER" /etc/webapp /etc/webapp/app.env
chmod 750 /etc/webapp
chmod 640 /etc/webapp/app.env

# --- 5. systemd service ---
log "Installing and starting the webapp service"
cp "$REPO_DIR/config/webapp.service" /etc/systemd/system/webapp.service
systemctl daemon-reload
systemctl enable webapp
systemctl restart webapp

# --- 6. nginx reverse proxy ---
log "Configuring nginx"
cp "$REPO_DIR/config/nginx-webapp.conf" /etc/nginx/sites-available/webapp
ln -sf /etc/nginx/sites-available/webapp /etc/nginx/sites-enabled/webapp
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable nginx
systemctl restart nginx

# --- 7. SSH hardening (only if a key is already authorized, to avoid lockout) ---
LOGIN_USER="${SUDO_USER:-root}"
LOGIN_HOME="$(getent passwd "$LOGIN_USER" | cut -d: -f6)"
if [ -s "$LOGIN_HOME/.ssh/authorized_keys" ]; then
    log "Applying SSH hardening"
    cp "$REPO_DIR/config/sshd-hardening.conf" /etc/ssh/sshd_config.d/01-hardening.conf
    sshd -t
    systemctl restart ssh
else
    log "WARNING: no authorized SSH key for $LOGIN_USER, skipping SSH hardening to avoid lockout"
fi

# --- 8. Firewall ---
log "Configuring firewall"
bash "$REPO_DIR/config/firewall.sh"

# --- 9. Verify ---
log "Verifying the app through nginx"
sleep 1
CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 http://localhost/health || true)
if [ "$CODE" = "200" ]; then
    log "SUCCESS: /health returned 200"
else
    echo "ERROR: /health returned '${CODE}'" >&2
    exit 1
fi
