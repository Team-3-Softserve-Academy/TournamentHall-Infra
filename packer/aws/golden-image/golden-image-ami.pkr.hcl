packer {
  required_plugins {
    amazon = {
      version = ">= 1.2.8"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

source "amazon-ebs" "base-image" {
  region               = "${var.region}"
  instance_type        = "${var.instance_type}"
  source_ami           = "${var.source_ami}"
  ssh_username         = "${var.ssh_username}"
  ssh_private_key_file = "${var.ssh_private_key_file}"
  ami_name             = "golden-image"
  user_data_file       = "packer/aws/golden-image/http/user-data"
}

build {
  name = "golden-image"
  sources = [
    "source.amazon-ebs.base-image"
  ]

  provisioner "shell" {
    inline_shebang  = "/bin/bash -e"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} sudo -S {{ .Path }}"
    inline = [
      "truncate -s 0 /etc/machine-id",
      "rm -f /var/lib/dbus/machine-id",
      "ln -s /etc/machine-id /var/lib/dbus/machine-id"
    ]
  }
}
