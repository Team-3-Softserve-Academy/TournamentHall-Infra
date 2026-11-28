# TournamentHall-Infra
Repository containing infrastructure for the Torunamenthall application
## Requirements
- Ansible installed locally
- Vagrant
- SSH client
## Setup
Generate ssh key-pair: `ssh-keygen -t ed25519 -f ~/.ssh/tournamenthall-ansible` 

In the root of the project create the following `create_ansible_user.sh` script:
```
ANSIBLE_PUBLIC_KEY=""

useradd -m ansible

mkdir /home/ansible/.ssh
touch /home/ansible/.ssh/authorized_keys
echo  "$ANSIBLE_PUBLIC_KEY" > /home/ansible/.ssh/authorized_keys

chown -R ansible:ansible /home/ansible

echo "ansible ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/100-ansible

```
Paste previously generated **public** key in the quotes after `ANSIBLE_PUBLIC_KEY` variable

Start ssh-agent: `eval $(ssh-agent -s)`

Add **private** key to the ssh-agent `ssh-add ~/.ssh/tournamenthall-ansible`

Insert the following line into Vagrantfile: `config.vm.provision "shell", path: "./create_ansible_user.sh"`. This should automacally create a user Ansible can connect to on each virtual machine on the first `vagrant up`

Run `vagrant up` and wait for all machines to be ready

Enter `/ansible` directoty and run `ansible-playbook site.yaml`, after which Anible shuld provision all hosts in it's inventory