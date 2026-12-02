#!/usr/bin/env bash
set -e

USER_ID=$(id -u)

# 1. Register arbitrary OpenShift UID, or detect the existing username for local runs
if ! whoami >/dev/null 2>&1; then
  USER_NAME="user"
  if [ -w /etc/passwd ]; then
    echo "${USER_NAME}:x:${USER_ID}:0:${USER_NAME} user:${HOME}:/bin/bash" >> /etc/passwd
  fi
else
  USER_NAME=$(id -un)
fi

# 2. Populate subordinate UID/GID ranges for the resolved username
if [ -w /etc/subuid ] && ! grep -q "^${USER_NAME}:" /etc/subuid; then
  echo "${USER_NAME}:10000:65536" >> /etc/subuid
fi
if [ -w /etc/subgid ] && ! grep -q "^${USER_NAME}:" /etc/subgid; then
  echo "${USER_NAME}:10000:65536" >> /etc/subgid
fi

# 3. Configure Podman storage driver (fuse-overlayfs if /dev/fuse exists, else vfs)
mkdir -p "${HOME}/.config/containers"
if [ ! -f "${HOME}/.config/containers/storage.conf" ]; then
  if [ -c /dev/fuse ] && [ -x /usr/bin/fuse-overlayfs ]; then
    cat <<'EOF' > "${HOME}/.config/containers/storage.conf"
[storage]
driver = "overlay"
[storage.options.overlay]
mount_program = "/usr/bin/fuse-overlayfs"
EOF
  else
    cat <<'EOF' > "${HOME}/.config/containers/storage.conf"
[storage]
driver = "vfs"
EOF
  fi
fi

# 4. Start rootless Podman API socket for Quarkus Dev Services / Testcontainers
if command -v podman >/dev/null 2>&1 && [ ! -S /tmp/podman.sock ]; then
  podman system service --time=0 unix:///tmp/podman.sock >/tmp/podman-service.log 2>&1 &
fi

exec "$@"
