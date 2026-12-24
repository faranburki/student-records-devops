// Runs on every new commit to main, dev or a demo branch.
// Any failing stage stops the pipeline, so a broken version is never pushed or deployed.
pipeline {
  agent any

  options {
    buildDiscarder(logRotator(numToKeepStr: '15'))
    disableConcurrentBuilds()
    skipDefaultCheckout()
    timeout(time: 45, unit: 'MINUTES')
    timestamps()
  }

  stages {
    stage('Checkout') {
      steps {
        deleteDir()
        script {
          env.COMMIT = checkout(scm).GIT_COMMIT
          env.IMAGE_TAG = "${env.BRANCH_NAME.replace('/', '-')}-${env.BUILD_NUMBER}-${env.COMMIT.take(7)}"
          env.BACKEND_IMAGE = "${env.ECR_REGISTRY}/student-records-backend:${env.IMAGE_TAG}"
          env.FRONTEND_IMAGE = "${env.ECR_REGISTRY}/student-records-frontend:${env.IMAGE_TAG}"
        }
      }
    }

    stage('Unit tests') {
      steps {
        sh 'scripts/unit-tests.sh'
      }
    }

    stage('SonarQube scan') {
      environment {
        SONAR_TOKEN = credentials('sonar-token')
        // The free SonarQube has no branch support, so other branches get their own project.
        SONAR_PROJECT = "${env.BRANCH_NAME == 'main' ? 'student-records' : 'student-records-' + env.BRANCH_NAME.replace('/', '-')}"
      }
      steps {
        // qualitygate.wait makes this stage fail when SonarQube finds bugs or security issues.
        sh '''
          docker run --rm --user "$(id -u):$(id -g)" \
            --env SONAR_HOST_URL --env SONAR_TOKEN --env SONAR_USER_HOME=/tmp/sonar \
            --volume "$PWD:/usr/src" sonarsource/sonar-scanner-cli \
            -Dsonar.projectKey="$SONAR_PROJECT" -Dsonar.projectName="$SONAR_PROJECT" \
            -Dsonar.qualitygate.wait=true
        '''
      }
    }

    stage('Build images') {
      steps {
        sh '''
          docker build --pull --tag "$BACKEND_IMAGE" app/backend
          docker build --pull --tag "$FRONTEND_IMAGE" app/frontend
        '''
      }
    }

    stage('Trivy scan') {
      steps {
        sh '''
          scripts/trivy-scan.sh "$BACKEND_IMAGE" backend
          scripts/trivy-scan.sh "$FRONTEND_IMAGE" frontend
        '''
      }
    }

    stage('UI tests') {
      steps {
        sh 'scripts/ui-tests.sh'
      }
    }

    stage('Push to ECR') {
      when { branch 'main' }
      steps {
        sh '''
          region=$(echo "$ECR_REGISTRY" | cut -d. -f4)
          docker run --rm amazon/aws-cli ecr get-login-password --region "$region" |
            docker login --username AWS --password-stdin "$ECR_REGISTRY"
          docker push "$BACKEND_IMAGE"
          docker push "$FRONTEND_IMAGE"
        '''
      }
      post {
        always { sh 'docker logout "$ECR_REGISTRY"' }
      }
    }

    stage('Deploy to Kubernetes') {
      when { branch 'main' }
      steps {
        sh '''
          ssh -i "$JENKINS_HOME/.ssh/deploy_key" -o StrictHostKeyChecking=accept-new "deploy@$APP_HOST" "
            set -e
            cd /opt/student-records
            git fetch --quiet origin
            git checkout --quiet --force $COMMIT
            scripts/deploy-k8s.sh $ECR_REGISTRY $IMAGE_TAG
          "
        '''
      }
    }
  }

  post {
    always {
      junit testResults: 'reports/*.xml', allowEmptyResults: true
      archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
      // Keep the disk of the CI server from filling up. The images are safe in ECR.
      sh '''
        docker image rm "$BACKEND_IMAGE" "$FRONTEND_IMAGE" > /dev/null 2>&1 || true
        docker image prune --force > /dev/null
        docker builder prune --force --keep-storage 3GB > /dev/null
      '''
    }
  }
}
