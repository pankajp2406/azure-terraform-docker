#cloud-config
# Rendered by Terraform templatefile() — do not edit the .tpl directly
# ${...} values are substituted by Terraform; no bash ${VAR} used here

package_update: true
package_upgrade: false

packages:
  - apt-transport-https
  - ca-certificates
  - curl
  - gnupg
  - lsb-release
  - jq
  - unzip
  - htop
  - net-tools

write_files:
  # ── Docker daemon config ────────────────────────────────────
  - path: /etc/docker/daemon.json
    permissions: "0644"
    content: |
      {
        "log-driver": "json-file",
        "log-opts": {
          "max-size": "10m",
          "max-file": "3"
        },
        "live-restore": true,
        "userland-proxy": false
      }

  # ── App environment variables for docker-compose ────────────
  - path: /opt/docker-setup/.env
    permissions: "0600"
    content: |
      STORAGE_ACCOUNT_NAME=${storage_account_name}
      STORAGE_ACCOUNT_KEY=${storage_account_key}
      IMAGES_CONTAINER=${storage_images_container}
      MONGODB_URI=${mongodb_connection_string}

  # ── Systemd service — starts docker-compose on boot ─────────
  - path: /etc/systemd/system/docker-compose-app.service
    permissions: "0644"
    content: |
      [Unit]
      Description=Docker Compose Application
      Requires=docker.service
      After=docker.service network-online.target
      ConditionPathExists=/opt/docker-setup/docker-compose.yml

      [Service]
      Type=oneshot
      RemainAfterExit=yes
      WorkingDirectory=/opt/docker-setup
      EnvironmentFile=/opt/docker-setup/.env
      ExecStart=/usr/bin/docker compose up -d --remove-orphans
      ExecStop=/usr/bin/docker compose down
      ExecReload=/usr/bin/docker compose pull && /usr/bin/docker compose up -d --remove-orphans
      TimeoutStartSec=300
      StandardOutput=journal
      StandardError=journal

      [Install]
      WantedBy=multi-user.target

  # ── Docker install script (executed in runcmd) ───────────────
  - path: /opt/install-docker.sh
    permissions: "0755"
    content: |
      #!/bin/bash
      set -euo pipefail
      echo "[setup] Installing Docker..."
      curl -fsSL https://get.docker.com | sh
      echo "[setup] Adding ${admin_username} to docker group..."
      usermod -aG docker ${admin_username}
      echo "[setup] Enabling Docker service..."
      systemctl enable docker
      systemctl start docker
      echo "[setup] Docker version: $(docker --version)"
      echo "[setup] Docker Compose version: $(docker compose version)"
      echo "[setup] Docker install complete."

runcmd:
  # Install Docker (compose v2 plugin bundled with get.docker.com)
  - [bash, /opt/install-docker.sh]

  # Create the full docker-setup directory tree (files copied later via SSH)
  - [mkdir, -p, /opt/docker-setup/apps/app1]
  - [mkdir, -p, /opt/docker-setup/apps/app2]
  - [mkdir, -p, /opt/docker-setup/apps/app3]
  - [mkdir, -p, /opt/docker-setup/fluent-bit]
  - [mkdir, -p, /opt/docker-setup/logrotate/logrotate.d]
  - [mkdir, -p, /opt/docker-setup/logrotate/scripts]
  - [mkdir, -p, /opt/docker-setup/nginx/conf.d]
  - [mkdir, -p, /opt/docker-setup/nginx/ssl]
  - [mkdir, -p, /opt/docker-setup/prometheus]
  - [chown, -R, "${admin_username}:${admin_username}", /opt/docker-setup]

  # Reload systemd so the new service unit is recognised
  - [systemctl, daemon-reload]

  # Signal that cloud-init is complete — provisioners wait for this
  - [touch, /tmp/cloud-init-done]
  - [bash, -c, "echo 'cloud-init done at $(date)' >> /var/log/setup.log"]
