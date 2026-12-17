# CSC418 Assignment 3 — Jenkins Controller/Agent

**Student:** Maha Ishaq
**Registration number:** `FA23-BAI-037`
**GitHub repository:** https://github.com/MahaIshaq04/devops-lab-mid

This project reuses the Midterm assignment submission portal, tests, and local report receiver.
The Jenkins pipeline is the CI workflow for Assignment 3; the legacy GitHub Actions workflow is
manual-only and remains for Midterm compatibility.

## Application and tests

The portal accepts a student name, registration number, assignment title, and HTTP/HTTPS
submission URL. Valid submissions are stored in SQLite and listed in the page.

Run locally with Python 3.10 or later:

```powershell
python app.py
```

Open http://127.0.0.1:8000. Run the integration tests and generate an actual test report:

```powershell
python scripts/run_tests.py
```

The tests cover successful save/listing, missing registration number, and rejected invalid URLs.
`test-report.json` records per-test outcomes, counts, failure messages, commit, timestamp, and
Jenkins job/build/node fields when invoked by Jenkins. The runner exits non-zero if any test
fails.

## Docker Controller, Agent, and portal

Docker Desktop with its Linux/WSL2 engine is required. Start the components:

```powershell
docker compose up -d --build
docker compose ps
```

Jenkins is available at http://localhost:8080; the portal is at http://localhost:8000.
The Controller and SSH Agent run in separate containers. Jenkins Configuration as Code sets the
Controller's built-in executor count to zero and defines one Agent executor on node/label
`fa23-bai-037-linux`. The Agent workspace is mounted separately from Jenkins home.

The Jenkins admin password is read from `%USERPROFILE%\.jenkins-secrets\jenkins-admin.env`.
The existing Agent private key is mounted read-only from
`%USERPROFILE%\.jenkins-secrets\fa23-bai-037-agent-key`. These files are outside the OneDrive
workspace and are not tracked; `/secrets/` is also excluded by `.gitignore`.

Assignment-specific resource names:

| Resource | Name |
|---|---|
| Controller container | `fa23-bai-037-jenkins-controller` |
| Agent container | `fa23-bai-037-jenkins-agent` |
| Agent node and label | `fa23-bai-037-linux` |
| Pipeline job | `fa23-bai-037-assignment-pipeline` |
| Controller volume | `fa23-bai-037-jenkins-home` |
| Agent workspace volume | `fa23-bai-037-agent-workspace` |
| Docker network | `fa23-bai-037-jenkins-network` |

CPU and memory caps are configured in `docker-compose.yml` (Controller: 2 CPUs/2 GiB;
Agent: 1 CPU/1 GiB). Show current utilization in PowerShell:

```powershell
docker stats fa23-bai-037-jenkins-controller fa23-bai-037-jenkins-agent
docker inspect --format '{{.Name}} CPU-nanocpus={{.HostConfig.NanoCpus}} memory-bytes={{.HostConfig.Memory}}' fa23-bai-037-jenkins-controller fa23-bai-037-jenkins-agent
docker volume ls --filter name=fa23-bai-037
```

To stop and restart only the Agent for the queue demonstration, keep Jenkins home and all
volumes intact:

```powershell
docker stop fa23-bai-037-jenkins-agent
# Schedule a build in Jenkins; verify it is queued for the offline label.
docker start fa23-bai-037-jenkins-agent
```

Wait for the Agent to reconnect and verify the queued build runs on it. Do not remove volumes
with `docker compose down -v`.

## Local report receiver

Run the receiver on the Windows host, outside Docker, before starting pipeline builds:

```powershell
python receiver.py
```

It listens on `0.0.0.0:5001`, accepts `POST /report`, and atomically saves the newest JSON to
`received/test-report.json`. The Jenkins Agent sends to
`http://host.docker.internal:5001/report`. The legacy `/reports` route is also retained for
Midterm compatibility. Optional authentication can be enabled by setting `REPORT_TOKEN` in
the receiver process and configuring the matching Jenkins environment secret.

## Jenkins pipeline job

Create a **Pipeline** job named `fa23-bai-037-assignment-pipeline` and configure:

1. **Pipeline definition:** Pipeline script from SCM.
2. **SCM:** Git; repository `https://github.com/MahaIshaq04/devops-lab-mid.git`.
3. **Branch:** `*/main`.
4. **Script path:** `Jenkinsfile`.
5. **Build Triggers:** Poll SCM, schedule `H/2 * * * *` (no public webhook/tunnel is assumed).

The root `Jenkinsfile` polls the GitHub repository every two minutes and uses the Agent label.
Stages: Checkout, Environment Check, Install Dependencies, Test, Generate Report, Archive
Artifacts, and Send Report. A failed test marks the build `FAILURE`, while later stages still
generate, archive, and send the actual JSON test report. The optional
`INJECT_VALIDATION_DEFECT` build parameter changes only the checked-out Agent workspace and is
provided for a controlled fail/pass demonstration; the next clean checkout restores the
committed source. Do not use the parameter for normal builds.

**Current local setup:** the assignment files are intentionally uncommitted and unpushed, as
requested. The live Jenkins job therefore uses an inline copy of the current root `Jenkinsfile`
and explicitly checks out `main` from the repository URL above; its SCM polling trigger is
configured and verified. After publishing these local project changes yourself, switch the job
to **Pipeline script from SCM** with the repository URL, branch `*/main`, and script path
`Jenkinsfile` so Jenkins loads the file directly from GitHub.

Reports include individual test results and counts plus repository, revision, job name, build
number, Agent name, build URL, workspace, timestamp, and final status. Jenkins artifacts are
available from each build's **Artifacts** page.

## Passing, failing, corrected demonstration

Run a normal build and record its number/result. For the controlled failure demonstration, run
the same job with `INJECT_VALIDATION_DEFECT` enabled. Verify the valid-submission test fails, the
build becomes `FAILURE`, and that build's report is both archived in Jenkins and delivered to
`received/test-report.json`. Run the job again with the parameter disabled; verify tests pass,
the source checkout is corrected, and the updated report is archived and received.

This parameter-based demonstration does not push a defect to GitHub. Assignment instructions
that require pushing separate passing/failing/corrected revisions require the student to perform
those pushes; no changes are pushed by this project setup.

## Troubleshooting

- **Agent offline:** check `docker compose ps`, `docker logs fa23-bai-037-jenkins-agent`, and
  Jenkins **Manage Jenkins → Nodes**. Confirm the node is `fa23-bai-037-linux`, SSH host is
  `fa23-bai-037-jenkins-agent`, port is 22, and the configured SSH credential matches the Agent
  public key. Preserve the existing Jenkins home/workspace volumes.
- **Job waits in queue:** ensure the Agent is online with one executor and the job label matches
  `fa23-bai-037-linux`. The Controller is intentionally configured with zero executors.
- **No report received:** start `python receiver.py` on the host first, check Windows firewall
  access, and confirm the Agent can reach `host.docker.internal:5001`.
- **Docker Desktop unavailable:** start Docker Desktop and verify `docker info` before
  `docker compose up`.
- **Pipeline script unavailable from GitHub:** make sure `Jenkinsfile` is present on the
  configured remote branch and the Jenkinsfile script path is exactly `Jenkinsfile`.

## Evidence to capture

Capture screenshots from your own running setup:

1. `docker compose ps` showing separate Controller, Agent, and portal containers.
2. Jenkins **Manage Jenkins → Nodes** showing Controller with 0 executors and the online
   `fa23-bai-037-linux` Agent with 1 executor.
3. Docker volume list and `docker stats` for Controller and Agent.
4. Pipeline console showing the job, build number, Agent name, and workspace.
5. Agent workspace contents and the Jenkins build history.
6. Successful build, failed build, and corrected successful build.
7. Archived `test-report.json` for each demonstration.
8. Local `received/test-report.json` showing the final report; preserve earlier failure evidence
   separately before it is replaced by the next run.
9. Agent stopped, build visibly queued, and the same queued build executing after Agent restart.

The report file is overwritten atomically on every delivery. Copy each required report to an
evidence location before starting the next demonstration.
