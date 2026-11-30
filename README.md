## Setting up Jenkins on your PC

### 1. Start the Jenkins VM

```
cd TournamentHall-Infra/jenkins
vagrant up
```

### 2. Unlock Jenkins

1. Open <http://192.168.56.252:8080> in your browser.
2. Get the initial admin password:

   ```
   vagrant ssh jenkins -c "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
   ```

3. Paste it, install suggested plugins then create your admin user.

### 3. Install the Ansible plugin

1. Jenkins - Plugins - Available plugins: Ansible.

2. Manage Jenkins - Tools - Ansible installations → Add Ansible:
   - Name: `ansible`
   - Path to ansible executables: `/usr/bin`

### 4. Add the SSH credential

1. Manage Jenkins - Credentials - System - Global credentials - Add Credentials.
2. Choose
SSH Username with private key
   - ID: `ansible-ssh-key`
   - Username: `ansible`
   - Private key: **Enter directly**, paste the private key that matches the public key baked into the golden image

### 5. Start the target VMs

From the repository root:

```
vagrant up
```

### 7. Create the pipeline job

1. New Item - Pipeline.
2. Under Pipeline:
   - Definition: Pipeline script from SCM
   - SCM: Git
   - Repository URL: `https://github.com/Team-3-Softserve-Academy/TournamentHall-Infra.git`
   - Branch Specifier: `*/main`
   - Script Path: `Jenkinsfile`
3. Build Now.

## Pre-commit

### How to use it?

Install pre commit with

```
pip install pre-commit
```

Then use the following command

```
pre-commit install --config .github/hooks/.pre-commit-config.yaml
```

It will install a hook to .git

Now pre-commits will run automatically

### You can also run pre-commit in your repo manually for all files with the following command from /hooks in .github:

```
pre-commit run --all-files
```

## Information on what the installed hooks do can be found here:

`*https://github.com/pre-commit/pre-commit-hooks/blob/main/.pre-commit-hooks.yaml*`

## You can also skip hooks with:

```
git commit -m "message" --no-verify
```

But this should be used in very rare situations.