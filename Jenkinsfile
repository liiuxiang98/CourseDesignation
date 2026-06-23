// CourseDesignation CI — 对应 GitHub Actions 的 Backend Tests + Frontend Build
// 快速体验：Jenkins 装在本机 Windows 上，创建 Pipeline 任务指向本仓库即可

pipeline {
    agent any

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Verify Tools') {
            steps {
                script {
                    if (isUnix()) {
                        sh '''
                            echo "=== Tool versions ==="
                            java -version
                            mvn -version
                            python --version
                            node --version
                            git --version
                        '''
                    } else {
                        bat '''
                            echo === Tool versions ===
                            java -version
                            mvn -version
                            python --version
                            node --version
                            git --version
                        '''
                    }
                }
            }
        }

        stage('Backend Tests') {
            steps {
                script {
                    if (isUnix()) {
                        sh '''
                            pip install -r tests/requirements.txt
                            pytest
                        '''
                    } else {
                        bat '''
                            pip install -r tests/requirements.txt
                            pytest
                        '''
                    }
                }
            }
        }

        stage('Frontend Build') {
            steps {
                dir('frontend') {
                    script {
                        if (isUnix()) {
                            sh 'npm ci && npm run build'
                        } else {
                            bat 'npm ci && npm run build'
                        }
                    }
                }
            }
        }
    }

    post {
        success {
            echo '✅ Pipeline 成功：接口测试 + 前端构建均通过'
        }
        failure {
            echo '❌ Pipeline 失败：请点开失败 Stage 查看控制台日志'
        }
    }
}
