# Server preparation
- Service user: `webapp` (system user, nologin shell)
- App dir: /opt/webapp (750, webapp:webapp)
- Config dir: /etc/webapp (750, root:webapp)
- Log dir: /var/log/webapp
- Packages: nginx, python3, curl, git, ufw, openssh-server, dnsutils, net-tools
