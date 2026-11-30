# Lightweight Linux VNC with Thorium Browser - Using Ubuntu for stability
FROM ubuntu:24.04 AS novnc-assets

RUN apt-get update \
    && apt-get download novnc \
    && mkdir -p /novnc \
    && dpkg-deb -x novnc_*.deb /novnc \
    && rm -rf /var/lib/apt/lists/*

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# Ubuntu 24.04's chromium-browser package is a Snap launcher. Use Debian's
# signed Bookworm Chromium packages while keeping Ubuntu as the base image.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    debian-archive-keyring \
    && printf '%s\n' \
        'deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian bookworm main' \
        'deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://security.debian.org/debian-security bookworm-security main' \
        > /etc/apt/sources.list.d/debian-chromium.list \
    && printf '%s\n' \
        'Package: *' \
        'Pin: release n=bookworm' \
        'Pin-Priority: 100' \
        '' \
        'Package: chromium chromium-common chromium-sandbox' \
        'Pin: release n=bookworm' \
        'Pin-Priority: 990' \
        > /etc/apt/preferences.d/debian-chromium \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
    # Core X11 and VNC components
    xvfb \
    x11vnc \
    websockify \
    # Window manager
    openbox \
    # Required for audio
    pulseaudio \
    libasound2t64 \
    alsa-utils \
    # Browser and its dependencies
    chromium \
    # Essential utilities
    fonts-liberation \
    curl \
    # X11 display configuration
    x11-xserver-utils \
    # Network and system tools
    dbus \
    dbus-x11 \
    iputils-ping \
    # C libraries for browser stability
    libc6 \
    libstdc++6 \
    # Cleanup
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean \
    && mkdir -p /root/.vnc \
    && mkdir -p /root/.config/openbox

# Create VNC startup script
RUN mkdir -p /etc/vnc
COPY vnc_startup.sh /etc/vnc/
RUN chmod +x /etc/vnc/vnc_startup.sh

# Copy OpenBox configuration
COPY openbox_rc.xml /root/.config/openbox/rc.xml

# noVNC's static client assets are all websockify needs at runtime.
COPY --from=novnc-assets /novnc/usr/share/novnc /usr/share/novnc

# Copy entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Open noVNC without embedding the VNC password in a URL.
RUN cat > /usr/share/novnc/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Thorium VNC</title>
</head>
<body style="margin: 0; padding: 0; overflow: hidden;">
    <script>
        // Redirect to vnc.html with proper parameters
        window.location.href = '/vnc.html?autoconnect=true';
    </script>
</body>
</html>
EOF

# Expose VNC port
EXPOSE 5900

# Expose noVNC web interface port
EXPOSE 6080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -fsS http://localhost:6080/vnc.html >/dev/null && curl -fsS http://127.0.0.1:9222/json/version >/dev/null && bash -c '</dev/tcp/127.0.0.1/5900'

# Start VNC server
ENTRYPOINT ["/entrypoint.sh"]
