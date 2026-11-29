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
//   headless             = "true"
}


build {
  name = "app-build"

  source "virtualbox-ovf.golden-image" {
    output_directory     = "output-boxes"
    vm_name              = "app"
  }

  provisioner "shell" {
    inline_shebang = "/bin/bash -e"
    inline = [
      "echo 'base' | sudo -S apt-get update -y",
      <<EOF
      echo 'base' | sudo -S apt-get install -y python3=3.14.3-0ubuntu2 \
                                               python3-pip=25.1.1+dfsg-1ubuntu2 \
                                               python3-venv=3.14.3-0ubuntu2
      EOF
      ,
      "python3 -m venv venv",
      "source venv/bin/activate",
      <<EOF
      pip install flask==3.1.3 \
                  flask-jwt-extended==4.7.4 \
                  sqlalchemy==2.1.9 \
                  psycopg2-binary==2.9.13 \
                  python-dotenv==1.2.4 \
                  gunicorn==27.0.1 \
                  minio==7.2.20
      EOF
    ]
  }

  post-processors {
    post-processor "vagrant" {
      keep_input_artifact = true
      output = "boxes/app.box"
    }
  }
}
