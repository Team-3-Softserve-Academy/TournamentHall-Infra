packer {
  required_plugins {
    amazon = {
      version = ">= 1.2.8"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

source "amazon-ebs" "base-image" {
  region               = "eu-north-1"
  instance_type        = "m7i-flex.large"
  source_ami           = "ami-029f62a8ff7987fd8"
  ssh_username         = "aws"
  ssh_private_key_file = "~/.ssh/packer_aws_key"
  ami_name             = "golden-image"
  user_data_file       = "packer/aws/http/golden-image/user-data"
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
