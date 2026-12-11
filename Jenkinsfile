
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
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
                    sh '''
                        set -eu
                        node --check server.js
                    '''
                    echo 'JavaScript syntax validation passed.'
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="devopsforge:${BUILD_NUMBER}"

                    docker build \
                        -t "$NEW_IMAGE" \
                        -t devopsforge:latest \
                        ./application

                    echo "Docker image built: $NEW_IMAGE"
                '''
            }
        }

        stage('Deploy Application') {
            steps {
                sh '''
                    set -eu

                    APP_NAME="devopsforge-app"
                    CANDIDATE="devopsforge-candidate"
                    BACKUP="devopsforge-app-backup"
                    NEW_IMAGE="devopsforge:${BUILD_NUMBER}"

                    # Verify the existing production container.
                    if ! docker inspect "$APP_NAME" >/dev/null 2>&1; then
                        echo "ERROR: Existing production container not found."
                        exit 1
                    fi

                    OLD_IMAGE_ID=$(docker inspect "$APP_NAME" \
                        --format='{{.Image}}')

                    echo "Previous image ID: $OLD_IMAGE_ID"
                    echo "New image: $NEW_IMAGE"

                    # Never overwrite an existing recovery container.
                    if docker inspect "$BACKUP" >/dev/null 2>&1; then
                        echo "ERROR: Backup container already exists."
                        echo "Inspect it before attempting another deployment."
                        exit 1
                    fi

                    # Health-check function.
                    wait_for_healthy() {
                        CONTAINER="$1"

                        for i in $(seq 1 30); do

                            STATUS=$(docker inspect "$CONTAINER" \
                                --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' \
                                2>/dev/null || echo "missing")

                            echo "$CONTAINER health: $STATUS"

                            if [ "$STATUS" = "healthy" ]; then
                                return 0
                            fi

                            if [ "$STATUS" = "unhealthy" ] || \
                               [ "$STATUS" = "missing" ] || \
                               [ "$STATUS" = "no-healthcheck" ]; then
                                return 1
                            fi

                            sleep 3
                        done

                        return 1
                    }

                    # STEP 1: Start candidate container.
                    echo "Starting candidate deployment..."

                    docker rm -f "$CANDIDATE" 2>/dev/null || true

                    docker run -d \
                        --name "$CANDIDATE" \
                        -p 127.0.0.1:3001:3000 \
                        "$NEW_IMAGE"

                    # STEP 2: Validate candidate health.
                    echo "Checking candidate health..."

                    if ! wait_for_healthy "$CANDIDATE"; then
                        echo "Candidate health check failed."

                        docker logs "$CANDIDATE" || true
                        docker rm -f "$CANDIDATE" || true

                        echo "Production application remains untouched."
                        exit 1
                    fi

                    echo "Candidate is healthy!"

                    # Candidate has passed. Remove it before production cutover.
                    docker rm -f "$CANDIDATE"

                    # STEP 3: Preserve the previous production container.
                    echo "Preserving previous production container..."

                    docker stop "$APP_NAME"
                    docker rename "$APP_NAME" "$BACKUP"

                    # STEP 4: Start the new production container.
                    echo "Starting new production deployment..."

                    if ! docker run -d \
                        --name "$APP_NAME" \
                        --restart unless-stopped \
                        -p 127.0.0.1:3000:3000 \
                        "$NEW_IMAGE"; then

                        echo "New deployment failed. Rolling back..."

                        docker rm -f "$APP_NAME" 2>/dev/null || true

                        docker rename "$BACKUP" "$APP_NAME"
                        docker start "$APP_NAME"

                        echo "Previous production container restored."
                        exit 1
                    fi

                    # STEP 5: Verify production health.
                    echo "Checking production health..."

                    if ! wait_for_healthy "$APP_NAME"; then
                        echo "Production health check failed."

                        docker logs "$APP_NAME" || true

                        echo "Rolling back to previous production container..."

                        docker rm -f "$APP_NAME" 2>/dev/null || true

                        docker rename "$BACKUP" "$APP_NAME"
                        docker start "$APP_NAME"

                        echo "Previous production container restored."
                        exit 1
                    fi

                    # STEP 6: Deployment successful.
                    echo "Production application is healthy!"

                    docker rm "$BACKUP"

                    echo "======================================"
                    echo "DEPLOYMENT SUCCESSFUL"
                    echo "Previous image: $OLD_IMAGE_ID"
                    echo "New image: $NEW_IMAGE"
                    echo "======================================"

                    docker ps --filter "name=$APP_NAME"
                '''
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: DevOpsForge CI/CD pipeline completed!'
        }

        failure {
            echo 'FAILED: Check the console output for details.'
        }

        always {
            echo 'DevOpsForge pipeline execution finished.'
        }
    }
}
