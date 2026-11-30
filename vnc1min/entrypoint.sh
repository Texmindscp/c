#!/bin/bash

# Entrypoint script for VNC + Browser container
set -e

echo "🚀 Starting Thorium Browser VNC Server..."

# Start PulseAudio daemon for audio support
pulseaudio --start --exit-idle-time=-1 2>/dev/null || true

# Ensure display is set
export DISPLAY=:1
export VNCDESKTOP="Thorium Browser Desktop"
export USER=root
export HOME=/root

# Keep the virtual display and VNC geometry in sync; smaller dimensions reduce
# both framebuffer work and the amount of screen data sent to VNC clients.
DISPLAY_WIDTH="${DISPLAY_WIDTH:-1280}"
DISPLAY_HEIGHT="${DISPLAY_HEIGHT:-720}"
DISPLAY_DEPTH="${DISPLAY_DEPTH:-24}"
if [[ ! "$DISPLAY_WIDTH" =~ ^[1-9][0-9]*$ ]] ||
    [[ ! "$DISPLAY_HEIGHT" =~ ^[1-9][0-9]*$ ]] ||
    [[ ! "$DISPLAY_DEPTH" =~ ^[1-9][0-9]*$ ]]; then
    echo "DISPLAY_WIDTH, DISPLAY_HEIGHT, and DISPLAY_DEPTH must be positive integers" >&2
    exit 1
fi
DISPLAY_GEOMETRY="${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}"
XVFB_SCREEN="${DISPLAY_GEOMETRY}x${DISPLAY_DEPTH}"
VNC_PASSWORD="${VNC_PASSWORD:-vnc}"
CHROMIUM_PROFILE_DIR=/root/.config/chromium

# Clean up any stale X locks
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1 2>/dev/null || true
mkdir -p /root/.vnc
x11vnc -storepasswd "$VNC_PASSWORD" /root/.vnc/passwd >/dev/null
chmod 600 /root/.vnc/passwd
mkdir -p "$CHROMIUM_PROFILE_DIR"
if ! pgrep -x chromium >/dev/null 2>&1; then
    rm -f "$CHROMIUM_PROFILE_DIR/SingletonLock" \
        "$CHROMIUM_PROFILE_DIR/SingletonCookie" \
        "$CHROMIUM_PROFILE_DIR/SingletonSocket"
fi

# Create X virtual framebuffer
echo "📺 Starting Xvfb..."
Xvfb :1 -screen 0 "$XVFB_SCREEN" -ac +extension RANDR +extension GLX 2>/dev/null &
XVFB_PID=$!

# Wait for X to start
sleep 3

# Start OpenBox window manager
echo "🪟 Starting Window Manager..."
openbox --replace 2>/dev/null &
OPENBOX_PID=$!

# Wait for OpenBox
sleep 2

# Start VNC server using x11vnc (attaches to existing X display)
echo "🖥️ Starting VNC Server on port 5900..."
x11vnc -display :1 \
    -forever \
    -shared \
    -rfbport 5900 \
    -geometry "$DISPLAY_GEOMETRY" \
    -rfbauth /root/.vnc/passwd \
    -desktop "Thorium Browser" \
    2>&1 &
VNC_X11VNC_PID=$!

# Wait for x11vnc to start and listen on port 5900
echo "⏳ Waiting for VNC server to be ready..."
for i in {1..30}; do
    if ps aux | grep -q "[x]11vnc -display"; then
        echo "✓ VNC server (x11vnc) detected"
        sleep 2
        break
    fi
    echo "   Attempt $i/30..."
    sleep 1
done

sleep 1

# Start noVNC web interface for browser access
echo "🌐 Starting noVNC Web Interface on port 6080..."
websockify --web=/usr/share/novnc --verbose 6080 localhost:5900 &
NOVNC_PID=$!

# Apply display settings
sleep 1
xrandr -s "$DISPLAY_GEOMETRY" 2>/dev/null || true

# Launch Chromium with container stability flags
echo "🌍 Starting Chromium Browser..."
DEFAULT_CHROMIUM_FLAGS="--no-sandbox --disable-gpu --remote-debugging-port=9222 --remote-debugging-address=0.0.0.0 --no-first-run --no-default-browser-check --disable-sync --disable-background-networking"
read -r -a CHROMIUM_ARGS <<< "${CHROMIUM_FLAGS:-$DEFAULT_CHROMIUM_FLAGS}"

if command -v chromium >/dev/null 2>&1; then
    BROWSER_BIN=chromium
elif command -v chromium-browser >/dev/null 2>&1; then
    BROWSER_BIN=chromium-browser
else
    echo "Chromium executable not found" >&2
    exit 1
fi

# Run Chromium as the container's main process so a browser failure restarts the service.
echo "Starting VNC and noVNC services..."
echo "📍 VNC Connection: localhost:5900"
echo "🌐 Web Browser: http://localhost:6080/vnc.html"
echo "🔧 Chromium Remote Debug: http://localhost:9222"
exec "$BROWSER_BIN" "${CHROMIUM_ARGS[@]}"
