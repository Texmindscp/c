# Operations Notes

## What changed and why

- **Kept Ubuntu 24.04 as the base and installed Chromium from signed Debian
  Bookworm packages.** Ubuntu's `chromium-browser` package is a Snap launcher
  and does not provide a usable browser in this container, so this change makes
  the browser actually launch while retaining Ubuntu.
- **Reduced unnecessary image contents.** The build copies only noVNC's static
  web assets instead of installing its extra runtime dependencies.
- **Improved desktop and browser runtime settings.** The Compose service
  provides more shared memory for Chromium and uses a smaller default display
  size to reduce rendering work and VNC traffic.
- **Made startup and access more reliable.** Startup applies the configured VNC
  password, removes stale Chromium singleton lock files when no Chromium
  process is running, and runs Chromium as the container's main process.
  Health checks cover noVNC, Chromium, and VNC.
- **Restricted published ports to localhost.** The desktop is available at
  `http://localhost:6080/vnc.html`; VNC is on `localhost:5900`. In Codespaces or
  VS Code remote environments, forward port 6080 if needed.

## Keep the project essentials stable

For routine use, start, stop, or restart the existing Compose service; do not
edit project files as part of each run. In particular, preserve the Ubuntu
24.04 base, the working Chromium installation, the startup/health-check
configuration, and the localhost-only port bindings. Do not remove the
`thorium-data` or `vnc-config` volumes during routine cleanup: they retain the
browser profile and VNC settings.

Only change these essentials when deliberately developing or troubleshooting
the project. Make a specific change, validate it, and document why it is
necessary rather than replacing working settings during normal startup.

## Routine commands

Run these from the `vnc1min` directory:

```bash
docker-compose up -d
docker-compose ps
docker-compose logs --tail=100
docker-compose stop
```

The default VNC password is `vnc`. Set `VNC_PASSWORD` in the Compose
environment (or a local `.env` file) to use a different password.
