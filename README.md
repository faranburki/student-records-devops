# Student Records App

DevOps semester project by Faran Burki (FA23-BCS-057).

A 3-tier web app for keeping student records, with a full DevOps setup around it. Everything runs on
live AWS servers. Nothing needs to be installed on a laptop, not even Docker Desktop: the setup is run
from AWS CloudShell in the browser.

| Tier | Technology | Folder |
| --- | --- | --- |
| Website | React, served by Nginx | `app/frontend` |
| API | Node.js, Express | `app/backend` |
| Database | PostgreSQL | `k8s/postgres.yaml`, `docker-compose.yml` |

## Architecture

```mermaid
flowchart LR
  dev[Developer] -->|push, pull request| gh[GitHub]
  gh --> actions[GitHub Actions]
  gh --> jenkins

  subgraph aws[AWS, created by Terraform and set up by Ansible]
    subgraph ci[CI server]
      jenkins[Jenkins] --> sonar[SonarQube]
      jenkins --> checks[Trivy, Playwright, Selenium]
    end
    ecr[(Amazon ECR)]
    subgraph app[App server]
      k8s[Kubernetes: website, API, database]
      compose[Docker Compose copy]
    end
    subgraph mon[Monitoring server]
      prom[Prometheus] --> graf[Grafana]
      prom --> alert[Alertmanager]
    end
    checks -->|images| ecr --> k8s
    jenkins -->|deploy| k8s
    prom -.->|metrics| app
    prom -.->|metrics| ci
  end

  user[User] --> k8s
```

## Where each tool is used

| Module | Tools | Files |
| --- | --- | --- |
| 1. Version control | Git, GitHub | branches `main`, `dev`, `feature/*`, pull requests |
| 2. Containers | Docker, Docker Compose, EC2, ECR | `app/*/Dockerfile`, `docker-compose.yml` |
| 3. Orchestration | Kubernetes (Minikube) | `k8s/` |
| 4. Automation | Terraform, Ansible | `infra/terraform`, `infra/ansible` |
| 5. CI/CD | Jenkins, GitHub Actions | `Jenkinsfile`, `.github/workflows/ci.yml` |
| 6. Testing | Playwright, Selenium with Pylenium | `tests/` |
| 7. Monitoring | Prometheus, Grafana, Alertmanager | `monitoring/`, `k8s/monitoring` |
| 8. Security | SonarQube, Trivy | `sonar-project.properties`, `scripts/trivy-scan.sh` |

## Set it up

You need an AWS account. Open [CloudShell](https://console.aws.amazon.com/cloudshell/home?region=us-east-1)
in the `us-east-1` region and run:

```bash
git clone https://github.com/faranburki/student-records-devops.git
cd student-records-devops
infra/setup-cloudshell.sh      # installs Terraform and Ansible in CloudShell
infra/up.sh YOUR_IP/32         # creates and sets up the servers, about 20 minutes
```

`YOUR_IP` is your own address, shown on <https://checkip.amazonaws.com>. Only that address can open
Jenkins, SonarQube, Grafana and Prometheus. The app itself is open to everyone. At the end the script
prints all the links. Jenkins then finds the repository and runs the first deployment by itself.

| Task | Command |
| --- | --- |
| Open the tools to everyone, for a demo | `infra/up.sh 0.0.0.0/0` |
| Limit them to one address again | `infra/up.sh YOUR_IP/32` |
| Stop the servers to save credit | `infra/power.sh stop` |
| Start them again | `infra/power.sh start` |
| Show scaling, self-healing and saved data | `infra/demo.sh scale`, `heal`, `data` |
| Take the app down to test the alert, then bring it back | `infra/demo.sh outage`, `recover` |
| See the app login password (user `admin`) | `cat infra/ansible/.secrets/app_admin_password` |
| Delete everything | `infra/destroy.sh` |

## The pipeline

Jenkins checks for new commits on `main`, `dev` and `demo/*` every 2 minutes.

1. Check out the code
2. Unit tests
3. SonarQube scan: stops on any bug, security issue, or less than 70% coverage
4. Build the Docker images
5. Trivy scan: stops on any critical vulnerability that has a fix
6. UI tests with Playwright and Selenium: stops if one fails
7. Push the images to Amazon ECR (`main` only)
8. Deploy to Kubernetes (`main` only)

GitHub Actions runs the tests and the Trivy scan on every pull request, before anything is merged.

## Passwords

Ansible makes a random password for every service on the first run. They are stored in
`infra/ansible/.secrets` in CloudShell, which Git ignores. The servers use IAM roles, so there are no
AWS keys on them.
