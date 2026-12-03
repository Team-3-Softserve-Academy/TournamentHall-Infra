packer {
  required_plugins {
    virtualbox = {
      version = "~> 1"
      source  = "github.com/hashicorp/virtualbox"
    }
    vagrant = {
      version = "~> 1"
      source  = "github.com/hashicorp/vagrant"
    }
  }
}

source "virtualbox-ovf" "golden-image" {
  source_path          = "output-base-image/golden-image.ovf"
  ssh_username         = "base"
  ssh_private_key_file = "~/.ssh/packer_key"
  ssh_timeout          = "1h"
  shutdown_command     = "echo 'base' | sudo -S shutdown -P now"
  headless             = "true"
}


build {
  name = "database-build"

  source "virtualbox-ovf.golden-image" {
    name             = "database"
    output_directory = "output-database"
    vm_name          = "database"
  }

  # Databaes, git and libraries for ansible
  provisioner "shell" {
    inline_shebang  = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
    inline = [
      "set -euo pipefail",
      "apt-get update -y",
      <<-EOF
      apt-get install -y git=1:2.53.0-1ubuntu1.2 \
                         postgresql \
                         python3-psycopg2=2.9.11-1build1 \
                         acl=2.3.2-2
      EOF
    ]
  }

  provisioner "file" {
    source      = ".env"
    destination = "/tmp/.env"
  }

  # Garage
  provisioner "shell" {
    inline_shebang  = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
    inline = [
      "set -euo pipefail",
      "apt-get update -y",
      "apt-get install -y curl",
      "mkdir -p /etc/garage",
      "curl -Lo /usr/local/bin/garage https://garagehq.deuxfleurs.fr/_releases/v2.5.0/x86_64-unknown-linux-musl/garage",
      "chmod 755 /usr/local/bin/garage",
      "source /tmp/.env",
      <<-EOF
      cat > /etc/garage/.env.garage << ENV_EOF
      GARAGE_DEFAULT_ACCESS_KEY=$GARAGE_DEFAULT_ACCESS_KEY
      GARAGE_DEFAULT_SECRET_KEY=$GARAGE_DEFAULT_SECRET_KEY
      GARAGE_DEFAULT_BUCKET=$GARAGE_DEFAULT_BUCKET
      ENV_EOF
      chmod 644 /etc/garage/.env.garage
      rm -f /tmp/.env
      EOF
      ,
      <<-EOF
      cat > /etc/garage.toml << TOML_EOF
      metadata_dir = "/var/lib/garage/meta"
      data_dir = "/var/lib/garage/data"
      db_engine = "sqlite"

      replication_factor = 1

      rpc_bind_addr = "[::]:3901"
      rpc_public_addr = "127.0.0.1:3901"
      rpc_secret = "$(openssl rand -hex 32)"

      [s3_api]
      s3_region = "garage"
      api_bind_addr = "[::]:3900"
      root_domain = ".s3.garage.localhost"
      public_endpoint = "http://s3.garage.localhost:3900"

      [s3_web]
      bind_addr = "[::]:3902"
      root_domain = ".web.garage.localhost"
      index = "index.html"

      [admin]
      api_bind_addr = "[::]:3903"
      admin_token = "$(openssl rand -base64 32)"
      metrics_token = "$(openssl rand -base64 32)"
      TOML_EOF
      chmod 644 /etc/garage.toml
      EOF
      ,
      "mkdir -p /etc/garage",
      <<-EOF
      cat > /etc/systemd/system/garage.service << 'UNIT_EOF'
      [Unit]
      Description=Garage Data Store
      After=network-online.target
      Wants=network-online.target

      [Service]
      Environment='RUST_LOG=garage=info' 'RUST_BACKTRACE=1'
      EnvironmentFile=/etc/garage/.env.garage
      ExecStart=/usr/local/bin/garage server --single-node --default-bucket
      StateDirectory=garage
      DynamicUser=true
      ProtectHome=true
      NoNewPrivileges=true
      LimitNOFILE=42000

      [Install]
      WantedBy=multi-user.target
      UNIT_EOF
      EOF
      ,
      "systemctl daemon-reload",
      "systemctl enable --now garage",
      "truncate -s 0 /etc/machine-id",
      "rm -f /var/lib/dbus/machine-id",
      "ln -s /etc/machine-id /var/lib/dbus/machine-id"
    ]
  }

  # Consul Client
  provisioner "shell" {
    inline_shebang  = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
    inline = [
      "set -euo pipefail",
      "apt-get update -y",
      <<EOF
      apt-get install -y git=1:2.53.0-1ubuntu1.2 \
                         curl=8.18.0-1ubuntu2.8 \
                         gnupg=2.4.8-4ubuntu3.1
      EOF
      ,
      "mkdir -p /usr/share/keyrings",
      "curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor --yes -o /usr/share/keyrings/hashicorp-archive-keyring.gpg",
      <<EOF
      CODENAME=$(. /etc/os-release && echo "$UBUNTU_CODENAME")
      if ! curl -fsSI "https://apt.releases.hashicorp.com/dists/$${CODENAME}/Release" >/dev/null 2>&1; then
        CODENAME="noble"
      fi
      echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $${CODENAME} main" \
        > /etc/apt/sources.list.d/hashicorp.list
      EOF
      ,
      "apt-get update -y",
      "apt-get install -y consul",
    ]
  }

  post-processors {
    post-processor "vagrant" {
      keep_input_artifact = true
      output              = "boxes/database.box"
    }
  }
}

