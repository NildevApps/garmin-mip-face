FROM eclipse-temurin:25-jdk-noble
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    curl xvfb x11vnc openbox novnc websockify xterm x11-utils dbus-x11 fonts-dejavu-core \
    libwebkit2gtk-4.1-0 libgtk-3-0t64 libsecret-1-0 libusb-1.0-0 libjpeg-turbo8 libpng16-16t64 \
    libglu1-mesa libgl1-mesa-dri libxtst6 unzip openssl git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
RUN apt-get update && apt-get install -y --no-install-recommends librsvg2-common shared-mime-info && rm -rf /var/lib/apt/lists/*
RUN if id ubuntu >/dev/null 2>&1; then userdel ubuntu; fi && useradd -u 1000 -m -s /bin/bash developer
COPY --chmod=755 infra/desktop infra/ciq infra/configure-openbox /usr/local/bin/
USER developer
ENV HOME=/home/developer DISPLAY=:99 WEBKIT_DISABLE_DMABUF_RENDERER=1
WORKDIR /workspace
CMD ["dbus-run-session", "--", "desktop"]

