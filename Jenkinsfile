
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        DOCKER_IMAGE = 'nilavarasan/dev'
        DOCKER_CREDENTIALS = 'dockerhub-creds'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh '''
                    git checkout -B dev origin/dev
                    echo "Building branch:"
                    git branch --show-current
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
                        set +x

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            -u "$DOCKERHUB_USER" --password-stdin

                        chmod +x build.sh
                        ./build.sh dev "$BUILD_NUMBER"
                    '''
                }
            }
        }

        stage('Deploy to GUVI') {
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

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            -u "$DOCKERHUB_USER" --password-stdin

                        docker pull "$IMAGE"

                        docker rm -f guvi-candidate 2>/dev/null || true

                        docker run -d \
                            --name guvi-candidate \
                            "$IMAGE"

                        HEALTHY=0

                        for i in $(seq 1 15); do
                            if docker exec guvi-candidate \
                                wget -qO- http://127.0.0.1/ >/dev/null; then
                                HEALTHY=1
                                break
                            fi
                            sleep 2
                        done

                        if [ "$HEALTHY" -ne 1 ]; then
                            docker logs guvi-candidate || true
                            docker rm -f guvi-candidate
                            echo "Candidate health check failed."
                            exit 1
                        fi

                        docker rm -f guvi-app-rollback 2>/dev/null || true

                        docker stop guvi-app
                        docker rename guvi-app guvi-app-rollback

                        if docker run -d \
                            --name guvi-app \
                            --restart always \
                            -p 80:80 \
                            "$IMAGE"; then

                            if docker exec guvi-app \
                                wget -qO- http://127.0.0.1/ >/dev/null; then

                                docker rm -f guvi-app-rollback
                                docker rm -f guvi-candidate
                                echo "GUVI deployment successful."

                            else
                                echo "New application failed. Rolling back."
                                docker logs guvi-app || true
                                docker rm -f guvi-app
                                docker rename guvi-app-rollback guvi-app
                                docker start guvi-app
                                docker rm -f guvi-candidate
                                exit 1
                            fi

                        else
                            echo "Deployment failed. Restoring previous app."
                            docker rename guvi-app-rollback guvi-app
                            docker start guvi-app
                            docker rm -f guvi-candidate
                            exit 1
                        fi
                    '''
                }
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
        success {
            echo 'Project 3 development pipeline completed successfully!'
        }
        failure {
            echo 'Project 3 pipeline failed. Check the console output.'
        }
    }
}
