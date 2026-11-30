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
  source_path          = "output-base-image/packer-base-image-1795912453.ovf"
  ssh_username         = "base"
  ssh_private_key_file = "~/.ssh/packer_key"
  ssh_timeout          = "1h"
  shutdown_command     = "echo 'base' | sudo -S shutdown -P now"
  // headless             = "true"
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
      <<EOF
      apt-get install -y git=1:2.53.0-1ubuntu1.1 \
                         postgresql \
                         python3-psycopg2=2.9.11-1build1 \
                         acl=2.3.2-2
      EOF
    ]
  }

  # Garage
  provisioner "shell" {
    inline_shebang  = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
    inline = [
      "set -euo pipefail",
      "apt-get update -y",
      "apt-get install -y curl",
      "mkdir -p garage",
      "curl -Lo garage/garage https://garagehq.deuxfleurs.fr/_releases/v2.5.0/x86_64-unknown-linux-musl/garage",
      "chmod +x garage/garage"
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
      apt-get install -y git=1:2.53.0-1ubuntu1.1 \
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
      "cloud-init clean --logs --machine-id"
    ]
  }

  post-processors {
    post-processor "vagrant" {
      keep_input_artifact = true
      output              = "boxes/database.box"
    }
  }
}

