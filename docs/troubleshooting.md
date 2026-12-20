# Troubleshooting

## Scenario 1: App service stopped
- **Symptom:** `curl localhost/health` returned 502 Bad Gateway.
- **What I checked:** `systemctl status webapp` (inactive), `ss -tlnp | grep 5000` (nothing listening), nginx error log (connection refused to 127.0.0.1:5000).
- **Root cause:** The webapp service was stopped, so nginx had nothing to proxy to.
- **Fix:** `sudo systemctl start webapp`, then confirmed 200 OK.
- **Prevention:** The service has `Restart=on-failure`; the health check script alerts when /health fails.

## Scenario 2: nginx proxying to the wrong port
- **Symptom:** 502 Bad Gateway while the app was running.
- **What I checked:** `systemctl status webapp` (running), `curl localhost:5000/health` (OK), nginx error log (connecting to port 5001).
- **Root cause:** `proxy_pass` in the nginx config pointed to 5001 instead of 5000.
- **Fix:** Corrected the port, ran `nginx -t`, reloaded nginx.
- **Prevention:** Always run `nginx -t` before reload and keep configs in Git.
