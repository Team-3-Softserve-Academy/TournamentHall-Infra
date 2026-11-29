pipeline {
  agent any

  options {
    disableConcurrentBuilds()
  }

  stages {
    stage('Install collections') {
      steps {
        dir('ansible') {
          sh 'ansible-galaxy collection install -r requirements.yaml'
        }
      }
    }

    stage('Check connectivity') {
      steps {
        dir('ansible') {
          ansibleAdhoc(
            installation: 'ansible',
            inventory: 'hosts.ini',
            hostPattern: 'web',
            module: 'ping',
            credentialsId: 'ansible-ssh-key',
            disableHostKeyChecking: true
          )
        }
      }
    }

    stage('Provision') {
      steps {
        dir('ansible') {
          ansiblePlaybook(
            installation: 'ansible',
            playbook: 'site.yaml',
            inventory: 'hosts.ini',
            limit: 'web',
            credentialsId: 'ansible-ssh-key',
            disableHostKeyChecking: true,
            colorized: true
          )
        }
      }
    }
  }
}
