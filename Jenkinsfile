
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
        DEPLOYMENT_NAME = 'devopsforge'
        CONTAINER_NAME = 'devopsforge'
        DOCKERHUB_REPO = 'daksh1212/devopsforge'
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
                    uname -a
                    node --version
                    npm --version
                    git --version
                    docker --version
                    kubectl version --client
                    minikube version
                    kubectl config current-context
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

                    LOCAL_IMAGE="devopsforge:${BUILD_NUMBER}"

                    echo "Building Docker image: $LOCAL_IMAGE"

                    docker build \
                        -t "$LOCAL_IMAGE" \
                        ./application

                    docker images devopsforge
                '''
            }
        }

        stage('Push Docker Image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu

                        LOCAL_IMAGE="devopsforge:${BUILD_NUMBER}"
                        REMOTE_IMAGE="${DOCKERHUB_REPO}:${BUILD_NUMBER}"

                        echo "Tagging Docker image..."

                        docker tag "$LOCAL_IMAGE" "$REMOTE_IMAGE"
                        docker tag "$LOCAL_IMAGE" "${DOCKERHUB_REPO}:latest"

                        echo "Logging in to Docker Hub..."

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            --username "$DOCKERHUB_USER" \
                            --password-stdin

                        echo "Pushing versioned image..."

                        docker push "$REMOTE_IMAGE"

                        echo "Pushing latest image..."

                        docker push "${DOCKERHUB_REPO}:latest"

                        docker logout

                        echo "Docker Hub push successful!"
                    '''
                }
            }
        }

        stage('Load Image into Minikube') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="${DOCKERHUB_REPO}:${BUILD_NUMBER}"

                    echo "Checking Minikube..."
                    minikube status

                    echo "Loading Docker Hub image into Minikube..."

                    minikube image load "$NEW_IMAGE"

                    echo "Verifying image inside Minikube..."

                    minikube image ls | grep "$DOCKERHUB_REPO"

                    echo "Image loaded successfully."
                '''
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="${DOCKERHUB_REPO}:${BUILD_NUMBER}"

                    echo "===== KUBERNETES DEPLOYMENT ====="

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

                    kubectl get deployment "$DEPLOYMENT_NAME" -o wide

                    echo "===== RUNNING PODS ====="

                    kubectl get pods -l app=devopsforge -o wide

                    echo "===== KUBERNETES SERVICE ====="

                    kubectl get service devopsforge-service

                    echo "Deployed image: $NEW_IMAGE"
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
            Docker image pushed to Docker Hub.
            Image deployed to Kubernetes.
            Application health check passed.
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
