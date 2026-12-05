# Create golden image, and put the result ami key into 'source_ami'
source_ami="none"
region="us-east-1"
instance_type="c7i-flex.large"
ssh_username="aws"
ssh_private_key_file="~/.ssh/packer_aws_key"