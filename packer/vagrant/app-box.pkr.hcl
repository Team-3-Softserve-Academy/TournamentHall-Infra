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
  name = "app-build"

  source "virtualbox-ovf.golden-image" {
    output_directory     = "output-boxes"
    vm_name              = "app"
    
  }

  # App dependencies
  provisioner "shell" {
    inline_shebang = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} echo 'base' | sudo -S {{ .Path }}"
    inline = [
      "apt-get update -y",
      <<-EOF
      apt-get install -y git=1:2.53.0-1ubuntu1.2 \
                         python3=3.14.3-0ubuntu2 \
                         python3-pip=25.1.1+dfsg-1ubuntu2 \
                         python3-venv=3.14.3-0ubuntu2
      EOF
      ,
      "python3 -m venv /home/vagrant/venv",
      "source /home/vagrant/venv/bin/activate",
      <<-EOF
      pip install flask==3.1.3 \
                  flask-jwt-extended==4.7.4 \
                  sqlalchemy==2.1.9 \
                  psycopg2-binary==2.9.13 \
                  python-dotenv==1.2.4 \
                  gunicorn==27.0.1 \
                  minio==7.2.20
      EOF
      ,
      "chown -R vagrant:vagrant /home/vagrant/venv"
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
      "truncate -s 0 /etc/machine-id",
      "rm -f /var/lib/dbus/machine-id",
      "ln -s /etc/machine-id /var/lib/dbus/machine-id"
    ]
  }

  # Fix same ip for boxes bug
  // provisioner "shell" {
  //   inline_shebang = "/bin/bash -e"
  //   inline = [
  //     EOF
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
      output = "boxes/app.box"
    }
  }
}
