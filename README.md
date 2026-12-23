# DevOps Intern Final Assessment

[![CI](https://github.com/s3koni/devops-intern-final/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/s3koni/devops-intern-final/actions/workflows/ci.yml)

A containerised NGINX application with an automated CI/CD pipeline,
HashiCorp Nomad orchestration, Consul service health checks, and
centralised log monitoring using Grafana Loki, Promtail, and Grafana.

  Detail               Value
  -------------------- ----------------------------------
  Project              DevOps Intern Final Assessment
  Application          NGINX
  Assessment date      22 December 2026
  Container registry   GitHub Container Registry (GHCR)
  Orchestration        HashiCorp Nomad
  Service discovery    HashiCorp Consul
  Monitoring           Grafana Loki, Promtail, Grafana

## Table of contents

1.  [Architecture](#1-architecture)
2.  [Repository structure](#2-repository-structure)
3.  [Prerequisites](#3-prerequisites)
4.  [Quick start](#4-quick-start)
5.  [Application](#5-application)
6.  [Shell scripts](#6-shell-scripts)
7.  [CI/CD pipeline](#7-cicd-pipeline)
8.  [Nomad deployment](#8-nomad-deployment)
9.  [Centralised log monitoring](#9-centralised-log-monitoring)
10. [Troubleshooting](#10-troubleshooting)
11. [Limitations and security
    considerations](#11-limitations-and-security-considerations)
12. [Verification summary](#12-verification-summary)

## 1. Architecture

The project follows this build, deployment, and observability flow:

``` text
                          GitHub Repository
                                 |
                         Push / Pull Request
                                 |
                         GitHub Actions CI
                                 |
                  +--------------+--------------+
                  |              |              |
                 Lint           Build           Test
                  |              |              |
                  +--------------+--------------+
                                 |
                         Publish on main
                                 |
                        GitHub Container
                         Registry (GHCR)
                                 |
                         Nomad Deployment
                                 |
                          Docker Driver
                                 |
                         NGINX Application
                                 |
                         Consul Health Check

  NGINX access logs -> Docker json-file -> Promtail -> Loki -> Grafana
```

## 2. Repository structure

``` text
devops-intern-final/
├── .github/
│   └── workflows/
│       └── ci.yml
├── app/
│   ├── Dockerfile
│   ├── index.html
│   └── nginx.conf
├── docs/
│   └── screenshots/
│       ├── loki-grafana-explore.png
│       └── loki-grafana-filtered-404.png
├── monitoring/
│   ├── docker-compose.yaml
│   ├── loki-config.yaml
│   ├── promtail-config.yaml
│   ├── loki_setup.md
│   └── grafana/
│       └── provisioning/
│           └── datasources/
│               └── loki.yaml
├── nomad/
│   └── nginx-app.nomad.hcl
├── scripts/
│   ├── healthcheck.sh
│   └── sysinfo.sh
├── .gitignore
└── README.md
```

## 3. Prerequisites

The following versions were used to implement and verify the project:

  Tool                 Tested version
  ------------------ ----------------
  Docker Engine               29.10.2
  Docker Compose                5.8.1
  Git                          2.98.0
  HashiCorp Nomad              1.11.3
  HashiCorp Consul             1.22.7
  ShellCheck                   0.12.0

Additional requirements:

-   Bash
-   `curl`
-   A running Docker daemon
-   A GitHub account for repository and GHCR access
-   A running Consul agent and Nomad agent for orchestration
-   Nomad configured with its Docker task driver

The supplied Nomad job expects the Nomad and Consul agents to use the
`devops-dc` datacenter. The Quick Start below only runs the application
locally with Docker; Nomad, Consul, and the monitoring stack are covered
in their respective sections.

## 4. Quick start

The following commands clone the repository, build the application
image, start the container, and check that it is responding.

``` bash
git clone https://github.com/s3koni/devops-intern-final.git
cd devops-intern-final
docker build -t devops-intern-final:local ./app
docker run -d --name devops-assessment -p 8080:8080 devops-intern-final:local
./scripts/healthcheck.sh
curl http://localhost:8080/
```

The health-check script should report:

``` text
SUCCESS: Application returned HTTP 200
```

The homepage displays the configured name, assessment date, and build
identifier. The default build identifier for a local build is `local`.

To stop and remove the container:

``` bash
docker rm -f devops-assessment
```

## 5. Application

The application uses Alpine Linux 3.21.3 with NGINX 1.26.3-r6 installed from the Alpine package repository.

### Container configuration

-   Runs as the unprivileged `nginx` user.
-   Listens on container port `8080`.
-   Serves a customised landing page.
-   Exposes `/healthz` as a plain-text HTTP health endpoint.
-   Writes access logs to standard output and error logs to standard
    error.
-   Uses `/tmp` for NGINX temporary and PID files.
-   Includes a Docker health check.
-   Hides the NGINX server version from HTTP responses.

### Build-time arguments

The landing page supports the following Docker build arguments:

  -----------------------------------------------------------------------
  Argument                Default                 Purpose
  ----------------------- ----------------------- -----------------------
  `USER_NAME`             `Sunkanmi Sekoni`         Name displayed on the
                                                  page

  `ASSESSMENT_DATE`       `2026-12-22`            Assessment date
                                                  displayed on the page

  `BUILD_SHA`             `local`                 Build identifier
                                                  displayed on the page
  -----------------------------------------------------------------------

To build with explicit values:

``` bash
docker build \
  --build-arg USER_NAME="Sunkanmi Sekoni" \
  --build-arg ASSESSMENT_DATE="2026-12-22" \
  --build-arg BUILD_SHA="local" \
  -t devops-intern-final:local \
  ./app
```

### Verify the application

``` bash
./scripts/healthcheck.sh
curl -i http://localhost:8080/healthz
curl http://localhost:8080/
```

The health endpoint should return HTTP `200` with the body `ok`. The
homepage should display the configured name, assessment date, and build
identifier.

## 6. Shell scripts

Both scripts use Bash strict mode (`set -euo pipefail`) and are
maintained as executable files.

### System information --- `scripts/sysinfo.sh`

Collects:

-   Current user and effective UID.
-   Hostname and kernel release.
-   Current date and time.
-   Root filesystem usage.
-   Memory usage calculated from `/proc/meminfo`.
-   Docker daemon status.

Run it from the repository root:

``` bash
./scripts/sysinfo.sh
```

### Application health check --- `scripts/healthcheck.sh`

Checks whether an application endpoint is reachable and returns HTTP
`200`.

Run against the default local application:

``` bash
./scripts/healthcheck.sh
```

Specify a different endpoint:

``` bash
./scripts/healthcheck.sh http://localhost:8080/healthz
```

The script exits successfully for HTTP `200`. It returns a non-zero exit
code and an error message if the endpoint cannot be reached or returns
another status code.

## 7. CI/CD pipeline

The GitHub Actions workflow is located at `.github/workflows/ci.yml`.

It runs on pushes to `main` and pull requests targeting `main`.

### Pipeline jobs

  -----------------------------------------------------------------------
  Job                                 Responsibility
  ----------------------------------- -----------------------------------
  Lint                                Runs ShellCheck against shell
                                      scripts and Hadolint against the
                                      Dockerfile

  Build                               Builds the application image using
                                      the commit SHA and saves it as an
                                      artifact

  Test                                Loads the image, starts the
                                      container, checks readiness, runs
                                      the health-check script, and
                                      verifies the homepage build
                                      identifier

  Publish                             Publishes the image to GHCR after
                                      the preceding jobs succeed on
                                      pushes to `main`
  -----------------------------------------------------------------------

### Image publishing

The publish job uses the GitHub-provided `GITHUB_TOKEN` with
`packages: write` permission.

Images are published to:

``` text
ghcr.io/s3koni/devops-intern-final
```

Each successful push to `main` publishes two tags:

-   The full Git commit SHA.
-   `latest`.

The commit-SHA tag provides a traceable deployment reference for the
Nomad job. The workflow does not publish images for pull requests.

## 8. Nomad deployment

The Nomad job specification is located at `nomad/nginx-app.nomad.hcl`.

### Job characteristics

-   Job type: `service`.
-   Group: `nginx`.
-   Task driver: Docker.
-   Container image: GHCR image selected through the `image_tag`
    variable.
-   CPU allocation: 100 MHz.
-   Memory allocation: 64 MB.
-   Network: dynamically allocated host port mapped to container port
    `8080`.
-   Service registration: Consul service `nginx-app`.
-   Health check: HTTP request to `/healthz` every 10 seconds, with a
    2-second timeout.

The job also defines restart and rescheduling policies. Its update
strategy uses one allocation at a time, a healthy deadline of two
minutes, and automatic rollback if an update fails.

### Deploy a published image

A running Nomad agent and Consul agent are required. The agents must be
configured for the `devops-dc` datacenter, and the Nomad client must
have the Docker driver enabled.

From the repository root, select a commit SHA that has already been
published to GHCR. For the current checked-out commit:

``` bash
IMAGE_TAG="$(git rev-parse HEAD)"
```

Validate the job:

``` bash
nomad job validate \
  -var="image_tag=${IMAGE_TAG}" \
  nomad/nginx-app.nomad.hcl
```

Submit the job:

``` bash
nomad job run \
  -var="image_tag=${IMAGE_TAG}" \
  nomad/nginx-app.nomad.hcl
```

Inspect deployment status and allocation details:

``` bash
nomad job status nginx-app
```

Use the allocation ID shown in the job status output to inspect a
specific allocation and its network details:

``` bash
nomad alloc status <allocation-id>
```

The job should report one desired, running, and healthy allocation. The
allocated host port can then be used to reach the application.

### Verify Consul health

``` bash
curl -sS \
  http://127.0.0.1:8500/v1/health/checks/nginx-app
```

The `nginx-http-health` check should report `passing` when the
application is healthy.

## 9. Centralised log monitoring

The monitoring stack is defined in `monitoring/docker-compose.yaml`.

### Components

  Component     Image version Responsibility
  ----------- --------------- -------------------------------------
  Loki                  3.5.1 Log storage and querying
  Promtail              3.5.1 Docker log discovery and collection
  Grafana              12.1.1 Log exploration and visualisation

### Log collection flow

1.  NGINX writes access logs to standard output.
2.  Docker stores container output using its `json-file` logging driver.
3.  Promtail discovers Docker containers through the Docker socket.
4.  Promtail filters for containers with a Nomad allocation ID.
5.  Promtail reads the corresponding Docker log files.
6.  Promtail forwards log entries to Loki.
7.  Grafana queries Loki through its provisioned data source.

### Start monitoring

Run from the repository root:

``` bash
docker compose -f monitoring/docker-compose.yaml pull
docker compose -f monitoring/docker-compose.yaml up -d
docker compose -f monitoring/docker-compose.yaml ps
```

Check Loki readiness:

``` bash
curl -i http://localhost:3100/ready
```

The readiness endpoint should return HTTP `200` and `ready`.

### Grafana access

Open <http://localhost:3000>.

Local assessment credentials:

  Field      Value
  ---------- ---------------------
  Username   `admin`
  Password   `devops-local-only`

The Loki data source is provisioned automatically.

### Log labels

Promtail attaches the following labels to collected application logs:

  Label              Description
  ------------------ ---------------------------------
  `job`              Log source, set to `nginx`
  `container`        Docker container name
  `service`          Nomad service name, `nginx-app`
  `nomad_alloc_id`   Nomad allocation identifier

### LogQL queries

All collected application logs:

``` logql
{job="nginx", service="nginx-app"}
```

HTTP 404 responses:

``` logql
{job="nginx", service="nginx-app"} |= "404"
```

HTTP 200 responses:

``` logql
{job="nginx", service="nginx-app"} |= "200"
```

Additional monitoring setup and verification notes are available in
[`monitoring/loki_setup.md`](monitoring/loki_setup.md).

### Monitoring screenshots

**Grafana Explore --- collected NGINX logs**

![Grafana Explore showing collected NGINX
logs](docs/screenshots/loki-grafana-explore.png)

**Grafana Explore --- filtered HTTP 404 responses**

![Grafana Explore showing filtered HTTP 404
responses](docs/screenshots/loki-grafana-filtered-404.png)

## 10. Troubleshooting

### Nomad reports that `image_tag` is unset

**Cause:** The job specification declares `image_tag` as a required
variable.

**Resolution:** Supply a published image tag when validating or
submitting the job:

``` bash
nomad job validate \
  -var="image_tag=<published-commit-sha>" \
  nomad/nginx-app.nomad.hcl
```

### Loki readiness initially returns HTTP 503

**Cause:** Loki may still be initialising its ingester after the
container starts.

**Resolution:** Allow the service to finish initialising, then retry:

``` bash
curl -i http://localhost:3100/ready
```

Proceed when the endpoint returns HTTP `200` and `ready`.

### Docker driver status is not available through the expected Nomad command

**Cause:** The `nomad plugin status -type=driver` command is not
supported by the Nomad CLI version used for this assessment.

**Resolution:** Inspect the Nomad client node instead:

``` bash
nomad node status
nomad node status -verbose <node-id>
```

Check the node's driver information for Docker availability and health.

### Logs do not appear in Loki

**Cause:** Promtail needs access to the Docker socket and Docker
container log files. It also filters for containers carrying a Nomad
allocation ID.

**Resolution:** Check the monitoring containers and Promtail logs:

``` bash
docker compose -f monitoring/docker-compose.yaml ps
docker logs assessment-promtail
```

Confirm that the Nomad-managed application container is running and that
the Docker logging driver is `json-file`.

## 11. Limitations and security considerations

This implementation is intended for a local assessment environment, not
an internet-facing production deployment.

-   The Nomad and Consul setup used for verification is a single-node
    development environment, not a highly available cluster.
-   Loki authentication is disabled and its storage is local.
-   Loki uses a replication factor of one and a configured retention
    period of seven days.
-   Grafana uses static local assessment credentials. Change them before
    any shared or production deployment.
-   Promtail runs with elevated permissions to access Docker logs and
    the Docker socket. Docker socket access effectively grants extensive
    control over the host.
-   The monitoring stack does not include TLS termination or
    internet-facing access controls.
-   GHCR publishing requires the appropriate GitHub package permissions.
    A private package also requires image-pull authentication on the
    Nomad client.

For production use, introduce appropriate authentication, TLS, secrets
management, access controls, persistent and resilient storage, and a
multi-node orchestration and monitoring design.

## 12. Verification summary

The following were verified during the assessment:

-   Shell scripts passed ShellCheck.
-   Dockerfile passed Hadolint in the GitHub Actions workflow.
-   The application image built successfully.
-   The application returned HTTP `200` on `/healthz`.
-   The homepage displayed the configured build identifier.
-   GitHub Actions completed the lint, build, and test jobs
    successfully.
-   The image was published to GHCR with commit-SHA and `latest` tags.
-   Nomad deployed one healthy NGINX allocation.
-   Consul reported the NGINX HTTP health check as passing.
-   Loki returned HTTP `200` from its readiness endpoint.
-   Promtail collected NGINX access logs from the Nomad-managed Docker
    container.
-   Grafana successfully queried and displayed the collected logs,
    including filtered HTTP 404 responses.

------------------------------------------------------------------------

Repository:
[github.com/s3koni/devops-intern-final](https://github.com/s3koni/devops-intern-final)
