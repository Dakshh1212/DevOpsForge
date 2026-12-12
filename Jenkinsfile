
pipeline {
    agent {
        label 'mac-agent'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        APP_NAME = 'devopsforge'
        DEPLOYMENT_NAME = 'devopsforge'
        CONTAINER_NAME = 'devopsforge'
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
                    set -eu

                    echo "===== ENVIRONMENT CHECK ====="

                    echo "Operating System:"
                    uname -a

                    echo "Node:"
                    node --version

                    echo "NPM:"
                    npm --version

                    echo "Git:"
                    git --version

                    echo "Docker:"
                    docker --version

                    echo "Kubectl:"
                    kubectl version --client

                    echo "Minikube:"
                    minikube version

                    echo "Kubernetes Context:"
                    kubectl config current-context

                    echo "Minikube Status:"
                    minikube status
                '''
            }
        }

        stage('Install Dependencies') {
            steps {
                dir('application') {
                    sh '''
                        set -eu
                        npm ci
                    '''
                }
            }
        }

        stage('Validate Application') {
            steps {
                dir('application') {
                    sh '''
                        set -eu

                        echo "Checking JavaScript syntax..."
                        node --check server.js

                        echo "Application validation successful."
                    '''
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="devopsforge:${BUILD_NUMBER}"

                    echo "Building Docker image: $NEW_IMAGE"

                    docker build \
                        -t "$NEW_IMAGE" \
                        -t devopsforge:latest \
                        ./application

                    echo "Docker image built successfully."

                    docker images devopsforge
                '''
            }
        }

        stage('Load Image into Minikube') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="devopsforge:${BUILD_NUMBER}"

                    echo "Checking Minikube..."

                    minikube status

                    echo "Loading Docker image into Minikube..."

                    minikube image load "$NEW_IMAGE"

                    echo "Verifying image inside Minikube..."

                    minikube image ls | grep 'devopsforge'

                    echo "Image loaded successfully."
                '''
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="devopsforge:${BUILD_NUMBER}"

                    echo "===== KUBERNETES DEPLOYMENT ====="

                    echo "Checking existing deployment..."

                    kubectl get deployment "$DEPLOYMENT_NAME"

                    echo "Updating Kubernetes image..."

                    kubectl set image \
                        deployment/"$DEPLOYMENT_NAME" \
                        "$CONTAINER_NAME"="$NEW_IMAGE"

                    echo "Waiting for rollout..."

                    if ! kubectl rollout status \
                        deployment/"$DEPLOYMENT_NAME" \
                        --timeout=180s; then

                        echo "Deployment failed. Attempting rollback..."

                        kubectl rollout undo \
                            deployment/"$DEPLOYMENT_NAME" || true

                        kubectl rollout status \
                            deployment/"$DEPLOYMENT_NAME" \
                            --timeout=120s || true

                        exit 1
                    fi

                    echo "Kubernetes rollout successful."

                    echo "===== DEPLOYMENT DETAILS ====="

                    kubectl get deployment "$DEPLOYMENT_NAME"

                    echo "===== RUNNING PODS ====="

                    kubectl get pods -l app=devopsforge -o wide

                    echo "===== KUBERNETES SERVICE ====="

                    kubectl get service devopsforge-service

                    echo "=================================="
                    echo "KUBERNETES DEPLOYMENT SUCCESSFUL"
                    echo "Image: $NEW_IMAGE"
                    echo "=================================="
                '''
            }
        }

        stage('Verify Application Health') {
            steps {
                sh '''
                    set -eu

                    PORT=18080
                    LOG_FILE=$(mktemp)

                    kubectl port-forward \
                        --address 127.0.0.1 \
                        service/devopsforge-service \
                        "$PORT:3000" >"$LOG_FILE" 2>&1 &

                    PF_PID=$!

                    cleanup() {
                        kill "$PF_PID" 2>/dev/null || true
                        wait "$PF_PID" 2>/dev/null || true
                        rm -f "$LOG_FILE"
                    }
                    trap cleanup EXIT

                    echo "Waiting for application health..."

                    READY=0
                    for i in $(seq 1 20); do
                        if curl -fsS \
                            "http://127.0.0.1:$PORT/health"; then
                            READY=1
                            break
                        fi
                        sleep 2
                    done

                    if [ "$READY" -ne 1 ]; then
                        cat "$LOG_FILE"
                        echo "Application health check FAILED"
                        exit 1
                    fi

                    echo
                    echo "Application health check PASSED!"
                '''
            }
        }

    }

    post {
        success {
            echo '''
            SUCCESS: DevOpsForge CI/CD pipeline completed!
            Docker image built and deployed to Kubernetes.
            '''
        }

        failure {
            echo '''
            FAILED: DevOpsForge pipeline failed.
            Check the Jenkins console output.
            '''
        }

        always {
            echo 'DevOpsForge pipeline execution finished.'
        }
    }
}
