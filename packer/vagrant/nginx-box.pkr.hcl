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
  name = "nginx-build"

  source "virtualbox-ovf.golden-image" {
    name             = "nginx"
    output_directory = "output-nginx"
    vm_name          = "nginx"
  }

  # Nginx, git
  provisioner "shell" {
    inline_shebang  = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
    inline = [
      "set -euo pipefail",
      "apt-get update -y",
      <<EOF
      apt-get install -y git=1:2.53.0-1ubuntu1.2 \
                         nginx=1.28.3-2ubuntu1.14
      EOF
      ,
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
      "apt-get install -y git=1:2.53.0-1ubuntu1.2 curl gnupg",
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

  # Fix same ip for boxes bug
  // provisioner "shell" {
  //   inline_shebang = "/bin/bash -e"
  //   execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
  //   inline = [
  //     <<-EOF
  //     cat > /etc/netplan/00-installer-config.yaml << 'FILE'
  //       network:
  //         version: 2
  //         ethernets:
  //           enp0s3:
  //             dhcp4: true
  //       FILE
  //     EOF
  //     ,
  //     "chmod 600 /etc/netplan/*.yaml",
  //     "netplan apply"
  //   ]
  // }

  post-processors {
    post-processor "vagrant" {
      keep_input_artifact = true
      output              = "boxes/nginx.box"
    }
  }
}

