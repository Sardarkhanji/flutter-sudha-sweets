#!/bin/bash
# =============================================================================
# Flutter Docker Environment — Quick Commands
# =============================================================================
# Source this file: source scripts/flutter-docker.sh
# Then use the shorthand functions below.
# =============================================================================

COMPOSE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Start the development environment
flutter-env-start() {
    echo "Starting Flutter development environment..."
    cd "$COMPOSE_DIR"
    HOST_UID=$(id -u) HOST_GID=$(id -g) docker compose up -d --build
    echo "Environment ready. Run 'flutter-env-shell' to enter."
}

# Enter the container shell
flutter-env-shell() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter bash
}

# Run any flutter command inside the container
flutter-run() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter "$@"
}

# Run any dart command inside the container
dart-run() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter dart "$@"
}

# Build APK
flutter-build-apk() {
    echo "Building Android APK..."
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter build apk --release
    
    # Copy APK to host
    local apk_path="restaurant_app/build/app/outputs/flutter-apk/app-release.apk"
    if [ -f "$apk_path" ]; then
        mkdir -p "$COMPOSE_DIR/builds"
        cp "$apk_path" "$COMPOSE_DIR/builds/restaurant-app-$(date +%Y%m%d-%H%M%S).apk"
        echo "APK exported to: $COMPOSE_DIR/builds/"
    fi
}

# Build App Bundle
flutter-build-bundle() {
    echo "Building Android App Bundle..."
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter build appbundle --release
}

# Run flutter doctor
flutter-doctor() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter doctor -v
}

# Run tests
flutter-test() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter test "$@"
}

# Get pub dependencies
flutter-pub-get() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter pub get
}

# Clean project
flutter-clean() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter flutter clean
    docker compose exec flutter flutter pub get
}

# ADB devices check
flutter-adb-devices() {
    cd "$COMPOSE_DIR"
    docker compose exec flutter adb devices
}

# Connect to wireless ADB device
flutter-adb-connect() {
    local ip="$1"
    local port="${2:-5555}"
    cd "$COMPOSE_DIR"
    docker compose exec flutter adb connect "${ip}:${port}"
}

# Stop environment
flutter-env-stop() {
    cd "$COMPOSE_DIR"
    docker compose down
}

# Destroy environment (including volumes)
flutter-env-destroy() {
    cd "$COMPOSE_DIR"
    docker compose down -v --rmi local
}

# Show logs
flutter-env-logs() {
    cd "$COMPOSE_DIR"
    docker compose logs -f flutter
}

echo "Flutter Docker commands loaded. Available commands:"
echo "  flutter-env-start      — Start development environment"
echo "  flutter-env-shell      — Enter container shell"
echo "  flutter-run <args>     — Run flutter command in container"
echo "  dart-run <args>        — Run dart command in container"
echo "  flutter-build-apk      — Build release APK"
echo "  flutter-build-bundle    — Build release App Bundle"
echo "  flutter-doctor          — Run flutter doctor"
echo "  flutter-test [args]     — Run tests"
echo "  flutter-pub-get         — Get pub dependencies"
echo "  flutter-clean           — Clean and rebuild"
echo "  flutter-adb-devices     — List ADB devices"
echo "  flutter-adb-connect IP  — Connect wireless ADB"
echo "  flutter-env-stop        — Stop environment"
echo "  flutter-env-destroy     — Remove everything"
echo "  flutter-env-logs        — Show container logs"
