# DevOps Project: Web App Behind nginx

A simple web app deployed on Ubuntu (WSL) as a DevOps exercise. The app runs as a managed background service under its own user, nginx sits in front of it as a reverse proxy, the server is secured, and everything is monitored and reproducible from this repository.

## Architecture

    Browser / curl
          |  HTTP (port 80)
          v
    [ ufw firewall: allows 22, 80, 443 only ]
          |
          v
    [ nginx ]  reverse proxy, listens on 0.0.0.0:80
          |  proxy_pass
          v
    [ Python app ]  127.0.0.1:5000, runs as user "webapp" via systemd
          |
          +-- /          serves index.html
          +-- /health    returns "OK"

## Repository layout

| Path | Purpose |
|---|---|
| `app/` | `app.py` (the web app) and `index.html` (the website) |
| `config/` | `webapp.service`, `nginx-webapp.conf`, `app.env.example`, `sshd-hardening.conf`, `firewall.sh` |
| `scripts/healthcheck.sh` | Checks disk, memory, CPU and `/health`, with timestamped logging |
| `setup.sh` | Rebuilds the whole server setup on a fresh Ubuntu VM |
| `docs/` | Server prep notes, troubleshooting write-up, merge conflict write-up |

## Setup (fresh Ubuntu VM)

    git clone git@github.com:ashlinjoseph82-star/ashlin_joseph_devops_project.git
    cd ashlin_joseph_devops_project
    sudo ./setup.sh

The script installs packages, creates the `webapp` user, deploys the app, starts the systemd service, configures nginx, hardens SSH (only if an authorized key exists), enables the firewall, and finally checks that `/health` returns 200.

## Configuration

Settings are not hard-coded. The app reads environment variables from `/etc/webapp/app.env` (template: `config/app.env.example`):

    APP_HOST=127.0.0.1
    APP_PORT=5000

## Usage

    curl -i http://localhost/health        # app via nginx
    systemctl status webapp                # service status
    ./scripts/healthcheck.sh               # run the monitoring check
    tail ~/healthcheck.log                 # check results

Health check thresholds can be changed, for example `DISK_MAX=50 ./scripts/healthcheck.sh`. Exit codes: 0 = OK, 1 = warning, 2 = script error.

## Security

- Dedicated `webapp` system user (no login shell); app files are `750`/`640`
- SSH: key login only, password login and root login disabled
- Firewall (ufw): default deny incoming; only 22, 80 and 443 allowed
- The app listens on 127.0.0.1 only, so it is reachable only through nginx

## Git workflow

- Two features were developed on separate branches and merged through pull requests: `feature/healthcheck` and `feature/setup-script`
- A merge conflict was created and resolved on purpose: see `docs/merge-conflict.md`
- Troubleshooting exercises: see `docs/troubleshooting.md`
- Release: `v1.0`# ashlin_joseph_devops_project
