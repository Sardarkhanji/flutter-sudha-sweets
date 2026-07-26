# =============================================================================
# Flutter Development Environment - Production Docker Image
# Restaurant Billing & Ledger Management System
# =============================================================================
# Multi-stage build for optimized image size
# Supports: Flutter SDK, Android SDK, Java 17, Firebase CLI, ADB
# =============================================================================

FROM ubuntu:22.04 AS flutter-dev

LABEL maintainer="Restaurant Billing App Team"
LABEL description="Isolated Flutter development environment with Android SDK"

# Prevent interactive prompts during build
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Kolkata

# -----------------------------------------------------------------------------
# System Dependencies
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
    # Core utilities
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    wget \
    ca-certificates \
    gnupg \
    lsb-release \
    # Build essentials
    build-essential \
    clang \
    cmake \
    ninja-build \
    pkg-config \
    # Libraries required by Flutter
    libgtk-3-dev \
    liblzma-dev \
    libstdc++-12-dev \
    # Android tools dependencies
    usbutils \
    android-tools-adb \
    # Fonts and rendering
    fonts-noto \
    fonts-noto-cjk \
    # Misc
    locales \
    sudo \
    vim \
    nano \
    jq \
    && rm -rf /var/lib/apt/lists/*

# Set locale
RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8

# -----------------------------------------------------------------------------
# Java JDK 17 (required for Android SDK / Gradle)
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-17-jdk-headless \
    && rm -rf /var/lib/apt/lists/*

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH="${JAVA_HOME}/bin:${PATH}"

# -----------------------------------------------------------------------------
# Create non-root developer user
# -----------------------------------------------------------------------------
ARG USER_UID=1000
ARG USER_GID=1000

RUN groupadd --gid ${USER_GID} developer \
    && useradd --uid ${USER_UID} --gid ${USER_GID} -m developer \
    && echo "developer ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/developer \
    && chmod 0440 /etc/sudoers.d/developer

# -----------------------------------------------------------------------------
# Android SDK
# -----------------------------------------------------------------------------
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=${ANDROID_HOME}
ENV PATH="${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/emulator:${PATH}"

RUN mkdir -p ${ANDROID_HOME}/cmdline-tools \
    && cd ${ANDROID_HOME}/cmdline-tools \
    && wget -q "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip" -O cmdline-tools.zip \
    && unzip -q cmdline-tools.zip \
    && mv cmdline-tools latest \
    && rm cmdline-tools.zip \
    && chown -R developer:developer ${ANDROID_HOME}

# Accept Android SDK licenses and install required components
RUN yes | sdkmanager --licenses > /dev/null 2>&1 || true \
    && sdkmanager --update \
    && sdkmanager \
        "platform-tools" \
        "platforms;android-34" \
        "build-tools;34.0.0" \
        "build-tools;33.0.1" \
        "extras;android;m2repository" \
        "extras;google;m2repository" \
    && chown -R developer:developer ${ANDROID_HOME}

# -----------------------------------------------------------------------------
# Flutter SDK
# -----------------------------------------------------------------------------
ENV FLUTTER_HOME=/opt/flutter
ENV PATH="${FLUTTER_HOME}/bin:${FLUTTER_HOME}/bin/cache/dart-sdk/bin:${PATH}"

ARG FLUTTER_VERSION=3.27.4

RUN git clone --depth 1 --branch ${FLUTTER_VERSION} \
    https://github.com/flutter/flutter.git ${FLUTTER_HOME} \
    && chown -R developer:developer ${FLUTTER_HOME}

# Switch to developer user for Flutter setup
USER developer

# Pre-cache Flutter artifacts
RUN flutter precache --android \
    && flutter config --no-analytics \
    && flutter config --android-sdk ${ANDROID_HOME} \
    && dart --disable-analytics \
    && yes | flutter doctor --android-licenses > /dev/null 2>&1 || true

# -----------------------------------------------------------------------------
# Node.js (for Firebase CLI)
# -----------------------------------------------------------------------------
USER root

RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Firebase CLI
# -----------------------------------------------------------------------------
RUN npm install -g firebase-tools \
    && chown -R developer:developer /usr/lib/node_modules

# -----------------------------------------------------------------------------
# Gradle (standalone, for manual builds if needed)
# -----------------------------------------------------------------------------
ENV GRADLE_HOME=/opt/gradle
ENV PATH="${GRADLE_HOME}/bin:${PATH}"

ARG GRADLE_VERSION=8.5

RUN wget -q "https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip" -O /tmp/gradle.zip \
    && unzip -q /tmp/gradle.zip -d /opt \
    && mv /opt/gradle-${GRADLE_VERSION} ${GRADLE_HOME} \
    && rm /tmp/gradle.zip \
    && chown -R developer:developer ${GRADLE_HOME}

# -----------------------------------------------------------------------------
# Flutter pub cache for developer user
# -----------------------------------------------------------------------------
USER developer

ENV PUB_CACHE=/home/developer/.pub-cache
ENV PATH="${PUB_CACHE}/bin:${PATH}"

ARG FLUTTERFIRE_CLI_VERSION=1.3.2
ARG MELOS_VERSION=6.3.2

# Install commonly used Dart tools
RUN dart pub global activate flutterfire_cli ${FLUTTERFIRE_CLI_VERSION} \
    && dart pub global activate melos ${MELOS_VERSION}

# -----------------------------------------------------------------------------
# Entrypoint and workspace
# -----------------------------------------------------------------------------
USER root

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Create workspace mount point
RUN mkdir -p /workspace && chown developer:developer /workspace

USER developer
WORKDIR /workspace

# ADB server port
EXPOSE 5037
# Flutter DevTools
EXPOSE 9100-9110
# Hot reload
EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["bash"]
