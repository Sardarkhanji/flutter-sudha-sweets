#!/bin/bash
# =============================================================================
# Flutter Development Container Entrypoint
# =============================================================================

set -e

echo "============================================="
echo "  Flutter Development Environment"
echo "  Restaurant Billing & Ledger System"
echo "============================================="

# Fix ownership if mounted volumes have different UIDs
if [ -d "/workspace" ]; then
    # Mark workspace as safe for git
    git config --global --add safe.directory /workspace
    git config --global --add safe.directory '*'
fi

# Ensure ADB server can communicate with host USB
if [ -e /dev/bus/usb ]; then
    echo "[✓] USB devices detected — ADB passthrough available"
    adb start-server 2>/dev/null || echo "[!] ADB server start deferred"
fi

# Ensure Gradle cache directory exists
mkdir -p /home/developer/.gradle
mkdir -p /home/developer/.android

# Accept Android licenses silently
yes | flutter doctor --android-licenses > /dev/null 2>&1 || true

# Print environment info
echo ""
echo "Environment:"
echo "  Flutter : $(flutter --version --machine 2>/dev/null | jq -r '.frameworkVersion' 2>/dev/null || flutter --version | head -1)"
echo "  Dart    : $(dart --version 2>&1 | head -1)"
echo "  Java    : $(java -version 2>&1 | head -1)"
echo "  Gradle  : $(gradle --version 2>/dev/null | grep 'Gradle' | head -1 || echo 'available')"
echo "  Node    : $(node --version)"
echo "  Firebase: $(firebase --version 2>/dev/null || echo 'available')"
echo "  ADB     : $(adb version 2>/dev/null | head -1 || echo 'available')"
echo ""
echo "Workspace: /workspace"
echo "============================================="
echo ""

# Execute the provided command
exec "$@"
