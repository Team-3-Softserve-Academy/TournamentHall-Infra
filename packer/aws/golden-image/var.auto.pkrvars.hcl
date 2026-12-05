# Key ami source only for us-east-1 region. In case of different region, set corresponding ami 
source_ami = "ami-072041e077e3ad7fb"
region="us-east-1"
instance_type="c7i-flex.large"
ssh_username="aws"
ssh_private_key_file="~/.ssh/packer_aws_key"