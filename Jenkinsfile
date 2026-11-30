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

    stage('Consul') {
      steps {
        script { provision('consul') }
      }
    }

    stage('Database') {
      steps {
        script { provision('database') }
      }
    }

    stage('Nginx') {
      steps {
        script { provision('web') }
      }
    }

    stage('Application') {
      steps {
        script { provision('application') }
      }
    }
  }
}

def provision(String group) {
  dir('ansible') {
    ansiblePlaybook(
      installation: 'ansible',
      playbook: 'site.yaml',
      inventory: 'hosts.ini',
      limit: group,
      credentialsId: 'ansible-ssh-key',
      disableHostKeyChecking: true
    )
  }
}
