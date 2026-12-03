variable "source_ami" {
  type    = string
  default = "ami-029f62a8ff7987fd8"
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "c7i-flex.large"
}

variable "ssh_username" {
  type    = string
  default = "aws"
}

variable "ssh_private_key_file" {
  type    = string
  default = "~/.ssh/packer_aws_key"
}
