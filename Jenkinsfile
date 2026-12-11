
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                echo 'Source code downloaded successfully.'
            }
        }

        stage('Check Environment') {
            steps {
                sh '''
                    echo "Checking installed tools..."
                    node --version
                    npm --version
                    git --version
                    docker --version
                '''
            }
        }

        stage('Install Dependencies') {
            steps {
                dir('application') {
                    sh 'npm ci'
                }
            }
        }

        stage('Validate Application') {
            steps {
                dir('application') {
                    sh 'node --check server.js'
                    echo 'JavaScript syntax validation passed.'
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    docker build \
                        -t devopsforge:${BUILD_NUMBER} \
                        -t devopsforge:latest \
                        ./application
                '''
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: DevOpsForge CI pipeline completed!'
        }

        failure {
            echo 'FAILED: Check the console output for details.'
        }

        always {
            echo 'DevOpsForge pipeline execution finished.'
        }
    }
}
