
pipeline {
    agent any

    environment {
        DOCKER_IMAGE = "nilavarasan/prod"
        CONTAINER = "guvi-prod"
        PORT = "8081"
    }

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
    }

    stages {

        stage('Checkout Master') {
            steps {
                git branch: 'master',
                    url: 'https://github.com/Nilaswathi/devops-projec-3.git'

                sh '''
                    set -eu

                    test "$(git branch --show-current)" = "master"

                    echo "Production branch verified"
                    echo "Commit: $(git rev-parse --short HEAD)"
                '''
            }
        }

        stage('Build and Push') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu

                        IMAGE="$DOCKER_IMAGE:$BUILD_NUMBER"

                        echo "$DOCKERHUB_TOKEN" |
                            docker login \
                            -u "$DOCKERHUB_USER" \
                            --password-stdin

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        echo "Building production image: $IMAGE"

                        docker build -t "$IMAGE" .

                        echo "Pushing production image: $IMAGE"

                        docker push "$IMAGE"

                        echo "Docker image pushed successfully"
                    '''
                }
            }
        }

        stage('Deploy Production') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu

                        IMAGE="$DOCKER_IMAGE:$BUILD_NUMBER"

                        # Docker Hub authentication
                        echo "$DOCKERHUB_TOKEN" |
                            docker login \
                            -u "$DOCKERHUB_USER" \
                            --password-stdin

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        # Pull private production image
                        echo "Pulling image: $IMAGE"

                        docker pull "$IMAGE"

                        # Clean up previous candidate if present
                        docker rm -f guvi-prod-candidate 2>/dev/null || true

                        # Start candidate container
                        echo "Starting production candidate"

                        docker run -d \
                            --name guvi-prod-candidate \
                            "$IMAGE"

                        # Candidate health check
                        HEALTHY=0

                        for i in $(seq 1 15); do

                            if docker exec guvi-prod-candidate \
                                wget -qO- http://127.0.0.1/ >/dev/null; then

                                HEALTHY=1
                                break
                            fi

                            sleep 2
                        done

                        if [ "$HEALTHY" -ne 1 ]; then

                            echo "Candidate health check failed"

                            docker logs guvi-prod-candidate

                            docker rm -f guvi-prod-candidate

                            exit 1
                        fi

                        echo "Candidate health check successful"

                        # Preserve existing production container
                        docker rm -f guvi-prod-rollback 2>/dev/null || true

                        if docker inspect guvi-prod >/dev/null 2>&1; then

                            docker stop guvi-prod

                            docker rename guvi-prod guvi-prod-rollback

                        fi

                        # Start new production container
                        if ! docker run -d \
                            --name guvi-prod \
                            --restart unless-stopped \
                            -p 8081:80 \
                            "$IMAGE"; then

                            echo "Production startup failed - rolling back"

                            docker rm -f guvi-prod 2>/dev/null || true

                            if docker inspect guvi-prod-rollback >/dev/null 2>&1; then

                                docker rename guvi-prod-rollback guvi-prod

                                docker start guvi-prod

                            fi

                            docker rm -f guvi-prod-candidate

                            exit 1
                        fi

                        # Production health check
                        HEALTHY=0

                        for i in $(seq 1 15); do

                            if docker exec guvi-prod \
                                wget -qO- http://127.0.0.1/ >/dev/null; then

                                HEALTHY=1
                                break
                            fi

                            sleep 2
                        done

                        # Rollback if production health check fails
                        if [ "$HEALTHY" -ne 1 ]; then

                            echo "Production health check failed - rolling back"

                            docker logs guvi-prod

                            docker rm -f guvi-prod

                            if docker inspect guvi-prod-rollback >/dev/null 2>&1; then

                                docker rename guvi-prod-rollback guvi-prod

                                docker start guvi-prod

                            fi

                            docker rm -f guvi-prod-candidate

                            exit 1
                        fi

                        # Deployment successful
                        docker rm -f guvi-prod-rollback 2>/dev/null || true

                        docker rm -f guvi-prod-candidate

                        echo "Production deployment successful"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'Production build, push and deployment successful!'
        }

        failure {
            echo 'Production deployment failed. Check Console Output.'
        }

        always {
            echo 'Production pipeline execution completed.'
        }
    }
}
