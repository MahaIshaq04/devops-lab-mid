pipeline {
    agent { label 'fa23-bai-037-linux' }

    triggers {
        pollSCM('H/2 * * * *')
    }

    parameters {
        booleanParam(
            name: 'INJECT_VALIDATION_DEFECT',
            defaultValue: false,
            description: 'For the assignment failure demonstration only; changes the checked-out Agent workspace.'
        )
    }

    options {
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    stages {
        stage('Checkout') {
            steps {
                git branch: 'main', url: 'https://github.com/MahaIshaq04/devops-lab-mid.git'
            }
        }

        stage('Environment Check') {
            steps {
                script {
                    if (!env.BUILD_URL) {
                        env.BUILD_URL = "http://localhost:8080/job/${env.JOB_NAME}/${env.BUILD_NUMBER}/"
                    }
                }
                sh 'python --version'
                sh 'git --version'
                sh '''
                    echo "JOB_NAME=${JOB_NAME}"
                    echo "BUILD_NUMBER=${BUILD_NUMBER}"
                    echo "NODE_NAME=${NODE_NAME}"
                    echo "WORKSPACE=${WORKSPACE}"
                    echo "BUILD_URL=${BUILD_URL}"
                '''
            }
        }

        stage('Install Dependencies') {
            steps {
                sh '''
                    python -m venv .venv
                    . .venv/bin/activate
                    if [ -f requirements.txt ]; then
                        python -m pip install -r requirements.txt
                    else
                        echo "No external Python dependencies are required."
                    fi
                '''
            }
        }

        stage('Test') {
            steps {
                catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                    script {
                        if (params.INJECT_VALIDATION_DEFECT) {
                            sh '''
                                python -c "from pathlib import Path; p=Path('app.py'); s=p.read_text(); old=\\"url.scheme in ('http', 'https')\\"; assert old in s, 'Expected validation expression was not found'; p.write_text(s.replace(old, \\"url.scheme in ('ftp',)\\", 1))"
                            '''
                        }
                        sh '''
                            export GITHUB_REPOSITORY=MahaIshaq04/devops-lab-mid
                            export GITHUB_REF_NAME=main
                            export GITHUB_SHA=$(git rev-parse HEAD)
                            export GITHUB_RUN_ID=${BUILD_NUMBER}
                            . .venv/bin/activate
                            python scripts/run_tests.py
                        '''
                    }
                }
            }
        }

        stage('Generate Report') {
            steps {
                sh '''
                    test -f test-report.json
                    python -c "import json,os; p='test-report.json'; r=json.load(open(p, encoding='utf-8')); r.update(job_name=os.environ['JOB_NAME'], build_number=os.environ['BUILD_NUMBER'], agent_name=os.environ['NODE_NAME'], build_url=os.environ['BUILD_URL'], workspace=os.environ['WORKSPACE']); assert r['total'] == len(r['tests']) and r['total'] == r['passed'] + r['failed'] + r['skipped']; open(p,'w',encoding='utf-8').write(json.dumps(r,indent=2)); print(json.dumps({k:r[k] for k in ('repository','branch','commit_sha','pipeline_run_id','job_name','build_number','agent_name','build_url','workspace','total','passed','failed','overall_status')}, indent=2))"
                '''
            }
        }

        stage('Archive Artifacts') {
            steps {
                archiveArtifacts artifacts: 'test-report.json', fingerprint: true
            }
        }

        stage('Send Report') {
            steps {
                catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                    sh '. .venv/bin/activate && REPORT_RECEIVER_URL=http://host.docker.internal:5001/report python scripts/send_report.py'
                }
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'test-report.json', allowEmptyArchive: true, fingerprint: true
        }
    }
}
