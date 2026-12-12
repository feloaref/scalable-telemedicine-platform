pipeline {
    agent any

    tools {
        nodejs 'Node22'
    }

    environment {
        APP_IMAGE            = 'telemedicine-app'
        MIGRATOR_IMAGE       = 'telemedicine-migrator'
        IMAGE_TAG            = "${env.BUILD_NUMBER}"
        COMPOSE_PROJECT_NAME = "telemedicine-${env.BUILD_NUMBER}"

        REGISTRY             = 'docker.io'
        REGISTRY_NAMESPACE   = 'hesham33h'
        REGISTRY_CREDENTIALS = 'registry-credentials'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_SHORT = sh(returnStdout: true, script: 'git rev-parse --short=7 HEAD').trim()
                }
            }
        }

        stage('Install dependencies') {
            steps {
                sh 'npm ci'
            }
        }

        stage('Lint') {
            steps {
                catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE') {
                    sh 'npm run lint'
                }
            }
        }

        stage('Typecheck') {
            steps {
                sh 'npm run typecheck'
            }
        }

        stage('Docker build') {
            steps {
                sh '''
                    set -e
                    docker build --target runner   -t "${APP_IMAGE}:${IMAGE_TAG}" .
                    docker build --target migrator -t "${MIGRATOR_IMAGE}:${IMAGE_TAG}" .
                '''
            }
        }

        stage('Trivy scan') {
            steps {
                sh '''
                    set -e
                    for image in "${APP_IMAGE}" "${MIGRATOR_IMAGE}"; do
                        trivy image --no-progress --exit-code 0 --severity HIGH,CRITICAL "${image}:${IMAGE_TAG}"
                        trivy image --no-progress --exit-code 0 --severity CRITICAL --ignore-unfixed "${image}:${IMAGE_TAG}"
                    done
                '''
            }
        }

        stage('Smoke test') {
            steps {
                withCredentials([
                    string(credentialsId: 'telemedicine-postgres-password', variable: 'POSTGRES_PASSWORD'),
                    string(credentialsId: 'telemedicine-jwt-secret', variable: 'JWT_SECRET')
                ]) {
                    sh '''
                        set -e

                        cleanup() {
                            rc=$?
                            if [ "$rc" -ne 0 ]; then
                                echo "Smoke test failed. Last container logs:"
                                docker compose logs --no-color --tail=100 || true
                            fi
                            docker compose down -v || true
                            rm -f .env
                        }
                        trap cleanup EXIT

                        printf 'POSTGRES_USER=postgres\\nPOSTGRES_PASSWORD=%s\\nPOSTGRES_DB=telemedicine\\nJWT_SECRET=%s\\n' "$POSTGRES_PASSWORD" "$JWT_SECRET" > .env
                       sed 's/"3000:3000"/"3010:3000"/' docker-compose.yml > docker-compose.smoke.yml
                       docker compose -f docker-compose.smoke.yml up -d --no-build

                        for i in $(seq 1 30); do
                            if docker compose exec -T app wget -qO- http://127.0.0.1:3000/api/health | grep -q '"ok":true'; then
                                echo "App is healthy."
                                exit 0
                            fi
                            echo "Waiting for the app ($i/30)..."
                            sleep 5
                        done

                        echo "App did not become healthy in time."
                        exit 1
                    '''
                }
            }
        }
         stage('Deploy') {
            steps {
                withCredentials([
                    string(credentialsId: 'telemedicine-postgres-password', variable: 'POSTGRES_PASSWORD'),
                    string(credentialsId: 'telemedicine-jwt-secret', variable: 'JWT_SECRET')
                ]) {
                    sh '''
                        set -e

                        printf 'POSTGRES_USER=postgres\\nPOSTGRES_PASSWORD=%s\\nPOSTGRES_DB=telemedicine\\nJWT_SECRET=%s\\n' "$POSTGRES_PASSWORD" "$JWT_SECRET" > .env

                        docker compose -p telemedicine-prod up -d --no-build

                        for i in $(seq 1 30); do
                            if docker compose -p telemedicine-prod exec -T app wget -qO- http://127.0.0.1:3000/api/health | grep -q '"ok":true'; then
                                echo "Deployed on http://localhost:3000"
                                exit 0
                            fi
                            echo "Waiting for the app ($i/30)..."
                            sleep 5
                        done

                        docker compose -p telemedicine-prod logs --no-color --tail=50
                        exit 1
                    '''
                }
            }
        }

        stage('Push to registry') {
            when {
                allOf {
                    expression { (env.BRANCH_NAME ?: env.GIT_BRANCH) in ['main', 'origin/main'] }
                    expression { currentBuild.currentResult in ['SUCCESS', 'UNSTABLE'] }
                }
            }
            steps {
                script {
                    if (env.REGISTRY_NAMESPACE == 'CHANGE_ME') {
                        error 'Set REGISTRY_NAMESPACE at the top of the Jenkinsfile (your Docker Hub or GHCR username) before pushing.'
                    }
                }
                withCredentials([
                    usernamePassword(
                        credentialsId: env.REGISTRY_CREDENTIALS,
                        usernameVariable: 'REGISTRY_USER',
                        passwordVariable: 'REGISTRY_PASSWORD'
                    )
                ]) {
                    sh '''
                        set -e

                        export DOCKER_CONFIG="${WORKSPACE}/.docker-registry"
                        mkdir -p "${DOCKER_CONFIG}"
                        trap 'docker logout "${REGISTRY}" || true; rm -rf "${DOCKER_CONFIG}"' EXIT

                        if ! printf '%s' "${REGISTRY_PASSWORD}" | docker login "${REGISTRY}" -u "${REGISTRY_USER}" --password-stdin; then
                            echo "WARNING: docker login failed, skipping push. Deploy will still run."
                            exit 0
                        fi

                        for name in "${APP_IMAGE}" "${MIGRATOR_IMAGE}"; do
                            remote="${REGISTRY}/${REGISTRY_NAMESPACE}/${name}"
                            for tag in "${IMAGE_TAG}" "${GIT_SHORT}" latest; do
                                docker tag "${name}:${IMAGE_TAG}" "${remote}:${tag}"
                                if ! docker push "${remote}:${tag}"; then
                                    echo "WARNING: push failed for ${remote}:${tag}. Continuing to Deploy."
                                fi
                                docker rmi "${remote}:${tag}" || true
                            done
                        done
                    '''
                }
            }
        }
    
    
    }
    post {
        always {
            sh '''
                printf 'POSTGRES_USER=x\\nPOSTGRES_PASSWORD=x\\nPOSTGRES_DB=x\\nJWT_SECRET=x\\n' > .env
                docker compose down -v || true
                rm -f .env

                docker rmi "${APP_IMAGE}:${IMAGE_TAG}" || true
                docker rmi "${MIGRATOR_IMAGE}:${IMAGE_TAG}" || true
            '''
            deleteDir()
        }
    }
}
