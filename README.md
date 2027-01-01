# ExactaPrep on AWS ECS Fargate

I containerised ExactaPrep, a Flask meal prep app, and deployed it on AWS ECS Fargate. I started off doing it manually through the AWS console, then recreated the infrastructure in Terraform and automated the releases with GitHub Actions.

When I released **My Recipes and Favourites**, ECS showed revision 9 in dev and revision 4 in prod. So how did I know I’d deployed the same image to both?

[Demo](#app-demo) · [Handover](#how-i-approached-the-handover) · [Architecture](#architecture) · **[Decisions](#engineering-decisions-and-trade-offs)** · [CI/CD](#cicd) · [Pipeline runs](#pipeline-screenshots) · [Troubleshooting](#what-went-wrong) · [Security](#what-i-changed-after-the-security-review) · [Local setup](#local-setup) · [AWS setup](#deploy-to-aws)

## App demo

ExactaPrep is a digital cookbook with 54 halal-friendly recipes across nine cuisines. Say you’re meal prepping for six and the recipe serves four. Change the servings and the app works out how much of each ingredient you need.

https://github.com/user-attachments/assets/a86d35b4-e87e-4e9d-b577-f3797c71ad96


I captured this on `https://tm.exactaprep.click` during my first AWS deployment. 

### How I tested a feature release

I tested the new features locally and pushed my feature branch. I checked GitHub Actions and, as expected, nothing deployed. Merging [PR #1](https://github.com/MHassanAli9511/ecs-project-exactaprep/pull/1) into `main` triggered CI.

| What I checked | What happened on that release |
| --- | --- |
| [CI #3](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52635457953) | All 64 pytest tests passed. The image passed the Grype check and CI pushed it to ECR. |
| [Dev](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52635691553/job/162884758355) | ECS reported `exactaprep-dev:9`. The revision matched the one CD had just registered and both smoke tests passed. |
| [Prod](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52635691553/job/162886350054) | ECS reported `exactaprep-prod:4`. The same checks passed using the same image tag. |

Each environment has its own task definition family, so the revision numbers can differ. I checked the **image tag** in both deployments. It was the full Git commit SHA, shortened here to [`0da8729`](https://github.com/MHassanAli9511/ecs-project-exactaprep/commit/0da872958981a0e3eb33c60fc179535788d89453).

<details>
<summary>See the Favourites feature during local testing</summary>

![The first recipe saved as a favourite during local testing](docs/screenshots/favourites.png)

</details>

## How I approached the handover

I wanted to mimic the handover you’d get from a developer at work. I picked the dishes, decided what the portion calculator needed to do and supplied the designs. I reviewed each phase before moving on. I set out the boundaries in [AGENTS.md](AGENTS.md) and agreed the stages in [PLAN.md](PLAN.md). Codex generated the app and its tests.

Before writing my [Dockerfile](Dockerfile), I went through the [developer handover](https://github.com/MHassanAli9511/ecs-project-exactaprep/blob/5a9a25e628bea9a55750789624d369cb13e74f89/README.md). I needed to know how to start the app, which files it actually needed and where it wrote its logs. I also had one question about running it on ECS.

**If I change the servings on one task and the next request goes to another, will I get the right quantities?**

The browser sends the recipe and serving count with each request. Each task has the same catalogue, so either can work it out. The handover checks ran two separate Gunicorn instances locally and compared the responses. That gave me the confidence to run two tasks in prod without sticky sessions.

When I added My Recipes and Favourites later on, I kept that data in the browser’s local storage. I could still replace either task without losing someone’s recipes. The downside is that opening the app on another device or even on the dev subdomain won’t bring those recipes across.

<details>
<summary>Why I created a virtual environment inside a Docker image</summary>

I was already isolating the app in a container, so why did I need a venv as well? It came down to how I was going to get the dependencies from the builder into the runtime image.

Installing them globally meant working out which directories to copy. I also looked at `pip --target`, which would have meant accounting for a separate import path. With a venv I could copy `/opt/venv` across in one go and keep the same path in both stages.

- I used Docker Hardened Images with Python 3.12 on Debian 13 in both stages so the venv would have a compatible interpreter. I kept the tags for readability and pinned the digests to control updates. I chose an image index when selecting my base so Docker could pick the right build for the platform.
- I copied [requirements.txt](requirements.txt) first, so changing a recipe wouldn’t invalidate the dependency layer. I installed just the runtime packages with `--no-cache-dir`.
- I copied `app.py`, `catalogue.py`, `portions.py`, the catalogue and image credits, templates and static files. My [.dockerignore](.dockerignore) keeps my local venv, tests, infrastructure and Git history out of the build context.

My first local build, `exactaprep:1.0.0`, showed 39.5 MB of content and 155 MB of disk usage in Docker. I checked the runtime user from inside the container with `os.getuid()`. The base image already ran as UID `65532`, so I didn’t create another user.

</details>

<details>
<summary>How the local checks influenced my Gunicorn and ECS settings</summary>

The handover included a clean install with just the production dependencies. Two local starts took about 0.13 seconds each and the app used roughly 33 MiB of proportional memory under light traffic. I used those figures as a starting point for dev. I’d need a load test to size it for real users.

The tests and Gunicorn use the same `app:create_app()` factory. I put `/opt/venv/bin` first on `PATH` and used the full path to Python in the entrypoint so I knew which interpreter started the app. The exec-form entrypoint starts `/opt/venv/bin/python -m gunicorn` directly so it can receive stop signals. One synchronous worker listens on `0.0.0.0:8000` so traffic arriving on the container’s network interface can reach it.

I disabled Flask debug mode, Python bytecode writes and the Gunicorn control socket. I sent access logs to stdout and errors to stderr. In ECS, `awslogs` sends them to CloudWatch. I could still see a task’s logs after ECS replaced it, as long as I kept the log group and the events were within retention.

</details>

I took over the deployment from there. I wrote the Dockerfile, tested the image locally and pushed it to ECR. I wanted to see the app working in AWS before I started writing Terraform, so I did the first deployment manually.

<details>
<summary>What I checked in the AWS console before moving to Terraform</summary>

I let ECS register the task IPs with the target group. I checked that both were healthy on port 8000, then tested the HTTP redirect and opened the app over HTTPS. That gave me a working setup to compare against when I changed the networking in Terraform.

![Two healthy IP targets from my original manual deployment](docs/screenshots/first-healthy-targets.png)

</details>

## Architecture

I deployed both environments in Stockholm (`eu-north-1`). This diagram shows the current [prod configuration](infra/prod/main.tf), including the [WAF changes](#what-i-changed-after-the-security-review) I added after the deployment screenshots.

![Animated ExactaPrep production architecture showing Route 53, the public ALB, two private Fargate tasks, image pulls from ECR and S3, CloudWatch Logs and GitHub Actions deployments](docs/diagrams/ExactaPrep-architecture.gif)

[View the static diagram](docs/diagrams/production.svg)

Route 53 points the domain at the Application Load Balancer (ALB). An HTTP request gets a `301` redirect to HTTPS. The ALB terminates TLS on port 443 using an ACM certificate and forwards the request over HTTP to a healthy task on port 8000.

I chose Fargate so I could run the app without managing EC2 hosts for it. With `awsvpc`, each task gets its own network interface and private IP. That’s why I set the [target group](infra/modules/alb/main.tf) to `ip`. ECS registers the new task IPs as it replaces the old ones.

| Setting | [Dev](infra/dev/main.tf) | [Prod](infra/prod/main.tf) |
| --- | --- | --- |
| Domain | `dev.exactaprep.click` | `tm.exactaprep.click` |
| ALB access | Runner NAT Elastic IP (`/32`) | Public |
| VPC | `10.0.0.0/22` | `10.1.0.0/22` |
| Subnets | Two public | Two public and two private |
| Fargate | One task in either public subnet | Two tasks in the private subnets |
| Per task | 0.25 vCPU, 512 MiB | 0.5 vCPU, 1 GiB |
| CloudWatch log retention | 7 days | 30 days |

<details>
<summary>Dev diagram and the checks I ran after deploying prod</summary>

![Animated dev architecture showing the runner testing the ALB via its NAT gateway and both ALB nodes routing to one Fargate task in either public subnet](docs/diagrams/ExactaPrep-dev-architecture.gif)

[View the static dev diagram](docs/diagrams/development.svg)

In prod I checked both targets were healthy and looked at the networking tab in ECS. I had one task in each Availability Zone and neither had a public IP. The ALB checks `/health` every 30 seconds with a five-second timeout. I set both thresholds to two and the expected response to HTTP 200.

![Production tasks in eu-north-1a and eu-north-1b with no public IPs](docs/screenshots/task-placement.png)

I checked CloudWatch as well. Each task was sending its own logs, so I could tell which one had handled a request.

![Two separate CloudWatch log streams for the prod tasks](docs/screenshots/prod-log-streams.png)

After my first prod apply created 38 resources, I used `curl -I` against the HTTP address to see the redirect without the browser following it for me.

![Terraform apply followed by a 301 redirect to the HTTPS listener on port 443](docs/screenshots/prod-https-redirect.png)

</details>

[Edit all four diagrams in draw.io](docs/diagrams/exactaprep.drawio)

## Engineering decisions and trade-offs

### Why did I split dev and prod?

I wanted to be able to destroy dev whilst prod was still serving the app. So I gave each environment its own VPC and Terraform state. Once I’d got dev working, I pulled the resources out into [nine modules](infra/modules/) and reused them for prod. That left the differences, like where the tasks run, in each environment’s `main.tf`.

Both ALBs needed subnets in two Availability Zones. One small task was enough to test a release in dev and kept my Fargate costs down. I reused the two public subnets I’d already created for the ALB. If that task goes down, dev can be unavailable whilst ECS replaces it. In prod I wanted a second healthy target available, so I ran two larger tasks across two private subnets.

<details>
<summary>Why the VPCs have different CIDRs and the private subnets have their own route table</summary>

I used `10.0.0.0/22` for dev and `10.1.0.0/22` for prod. Each range gave me room for four `/24` subnets. A smaller `10.2.0.0/24` was enough for one runner. I kept the ranges separate so I wouldn’t have to renumber them if I wanted to connect the VPCs later.

One thing I had to be careful with when reusing my [routing module](infra/modules/routing/main.tf) was that every subnet I passed into it would use a default route to the internet gateway. Calling a subnet private wouldn’t change that.

So I only passed in the public subnets. The module uses `count` to create one association per subnet in the list. I created a separate [route table in prod](infra/prod/main.tf) for the private ones. The local route already covered the interface endpoints and the S3 gateway endpoint added its own route. I didn’t need a default route there.

</details>

### Why did I use a NAT gateway for the runner but leave it out of prod?

In my first manual deployment I gave the tasks public IPs so they could pull the image and send logs. For prod I’d planned a NAT gateway in each public subnet. Then I traced a request from the browser to the app and back.

The task sends its response straight back to the ALB over the private network. There’s no NAT gateway involved. So what connections did the tasks need to start themselves?

The recipes and photos were already in the image. The tasks needed ECR to pull it, S3 for the image layers and CloudWatch Logs to send the logs. I could reach all three privately using [VPC endpoints](infra/modules/vpc-endpoints/main.tf). So I set `assign_public_ip = false` in both environments, including dev where the task sits in a public subnet.

The runner still had to reach GitHub and download packages. So I gave it a NAT gateway. The Elastic IP gave me a fixed address to allow through the dev ALB once I moved the smoke tests from my laptop to the runner.

> Routes determine reachability, whilst security groups determine permission. You need both.

<details>
<summary>Exactly what I allowed between the ALB, tasks and endpoints</summary>

Task IPs change during a deployment, so I [referenced security groups](infra/modules/security/main.tf) instead of maintaining a list of IPs.

| From | To | What I allowed |
| --- | --- | --- |
| Runner’s Elastic IP in dev, public IPv4 in prod | ALB | TCP 80 for the redirect and 443 for HTTPS |
| ALB security group | ECS security group | TCP 8000 for the app and health checks |
| ECS security group | Interface endpoint security group | TCP 443 for ECR API, ECR Docker registry and CloudWatch Logs |
| ECS security group | AWS-managed S3 prefix list | TCP 443 for the image layers |

I allowed the ALB to send traffic and the tasks to receive it. I did the same for traffic from the tasks to the interface endpoints. The security groups are stateful, so I didn’t need separate rules for the replies.

I enabled private DNS for all three interface endpoints in both task subnets. Those endpoints incur hourly charges in each Availability Zone, even when the app is idle. What I gained was control over what the tasks could reach. If I added a feature that called an external API, I’d need to revisit that decision.

</details>

<details>
<summary>How I handled two different types of endpoint in one Terraform module</summary>

Initially my loop tried to attach a security group to S3 as well. The S3 gateway endpoint needs a route table association. Only the interface endpoints need subnet IDs and security groups.

I kept one `for_each` over a map keyed by service. Using `lookup(each.value, "security_group_ids", null)` meant I could leave that field out of the S3 entry altogether. I did the same for the other optional arguments.

I also ran into a dependency cycle. The endpoints needed the security group ID, whilst the security group needed the S3 prefix list ID. I looked up the regional S3 prefix list separately with `data.aws_prefix_list.s3_pl` in the environment root. That gave the security module what it needed before Terraform created the endpoints.

</details>

### Why I kept the certificates separate

I wanted dev and prod running at the same time so I could test a release on `dev.exactaprep.click` whilst `tm.exactaprep.click` was still on the previous version. I used two subdomains in the same Route 53 hosted zone with a certificate for each.

I requested both certificates in AWS Certificate Manager (ACM), validated them through DNS and left export disabled. The private keys stay in ACM. My [ALB module](infra/modules/alb/main.tf) looks up the issued certificate by domain name and passes its ARN to the HTTPS listener.

That way I could destroy dev and reuse its certificate when I brought it back up. The certificate has to be issued before the first apply. Terraform manages the listener and the [Route 53 alias](infra/modules/route53/main.tf) that points the subdomain at the current ALB.

<details>
<summary>Why I separated the hosted zone name from the domain name</summary>

I initially used the same value for both. When Terraform went looking for the hosted zone, I’d effectively asked it to find `tm.exactaprep.click`. My zone was `exactaprep.click`.

I split that into `hosted_zone_name` and `domain_name`. The zone stays the same. The alias and certificate lookup change with the environment. I also kept the ACM validation CNAMEs separate from the A aliases that take users to the app.

</details>

### How I made sure destroying dev only removed dev

I started with local state because the [bootstrap configuration](infra/bootstrap/main.tf) creates the S3 bucket it uses. Once the bucket existed, I ran `terraform init -migrate-state`. I enabled versioning, AES-256 encryption and public access blocking, then gave bootstrap, dev, prod and the runner separate state keys.

The private ECR repository also lives outside both environments. That gave me somewhere to push the first image before ECS existed, and meant I could rebuild an environment from an existing image. When I tested the [destroy workflow](#pipeline-screenshots), it removed the 33 resources I’d just provisioned in dev.

<details>
<summary>Why I used S3 locking as well as GitHub Actions concurrency</summary>

I grouped the AWS-backed Plan, Apply and Destroy jobs by environment. If an apply is already in progress for dev, another workflow targeting dev has to wait. I set `cancel-in-progress: false` so a new run wouldn’t interrupt a change halfway through.

GitHub can’t see me running `terraform apply` from my laptop. That’s where `use_lockfile = true` in the [S3 backend](infra/dev/backend.tf) comes in. Terraform has to acquire the lock for that state before it can make the change. Prod uses its own key and lock.

</details>

## CI/CD

I wanted to release a feature without running `terraform apply`. [CI](.github/workflows/ci.yml) runs pytest, builds one image, scans it with Grype and pushes it to my private ECR repository. [CD](.github/workflows/cd.yml) deploys that image to dev, checks it and then promotes it to prod.

![Application delivery on the EC2 runner and Terraform workflows on GitHub-hosted runners](docs/diagrams/delivery.svg)

### What if my smoke tests passed against the old version?

I enabled the ECS deployment circuit breaker with rollback. That left me with a problem. If ECS rolled back to the last working revision, the app could still return `{"status":"ok"}`. How would I know which version I’d just tested?

1. I wait for the ECS service to stabilise and compare the task definition ARN from the deploy step with the one the service is using.
2. If the expected ARN is empty or the two differ, the job fails. Otherwise I call `/health` over HTTPS, check the JSON status and request the homepage.
3. Prod depends on the whole dev job succeeding. It uses the same image tag and repeats the checks against the prod service and domain.

I considered adding a manual approval before prod. For a personal cookbook with no user accounts, I was happy to promote automatically once those checks passed.

<details>
<summary>How I made sure CD picked up the image that passed CI</summary>

I enabled immutable tags and scanning on push in ECR. The [Dockerfile](Dockerfile) digests pin the base images I build from. The full Git SHA identifies the version of ExactaPrep I’ve built. ECR stops me overwriting an existing tag with a different image.

One thing I picked up with `workflow_run` is that a completed run could have failed. I check the CI conclusion is `success` before deploying. I use `github.event.workflow_run.head_sha` for the tag so CD takes the commit from the run that triggered it, even if another change has reached `main` in the meantime.

I let a newer push cancel a superseded CI build. Once CD has started replacing tasks, I want it to finish, so deployments share a concurrency group with cancellation disabled.

</details>

<details>
<summary>How I stopped Terraform undoing a release</summary>

Say Terraform creates the service on revision 1 and CD moves it to revision 2. If I then change a security group and run an apply, Terraform could point the service back to revision 1.

I added `ignore_changes = [task_definition]` to the [ECS service](infra/modules/ecs/main.tf). Terraform creates the initial revision. CD reads the definition currently attached to each service, changes the image and registers a new revision. That keeps dev’s CPU, memory and log settings separate from prod’s.

There’s a trade-off. If I change the task definition in Terraform, for example to make the root filesystem read-only, I also have to point the service at that new revision deliberately. An image-only deployment will carry forward the settings from the current one.

</details>

### Why I used two types of runner

I used a [self-hosted EC2 runner](infra/runner/main.tf) for the app because I wanted to provision it myself, automate registration and work through the permissions. By the time I got to the Terraform workflows, I’d already taken that runner down. I kept those jobs on GitHub-hosted runners so I could manage either environment without paying to bring EC2 and the NAT gateway back up.

One thing I had to get my head around was that **the EC2 instance and the workflow running on it are two different identities**. Registering a runner shouldn’t give the instance permission to deploy to prod. I used separate [IAM roles](infra/bootstrap/iam.tf) so the workflows could get temporary AWS credentials through GitHub OIDC.

<details>
<summary>Runner network, Session Manager and automatic registration</summary>

![Runner VPC with a private EC2 instance, public NAT gateway and separate instance and workflow identities](docs/diagrams/runner.svg)

I split the runner VPC into two `/25` subnets in one Availability Zone. The NAT gateway sits in the public one and the `t3.medium` instance sits in the private one. I used Session Manager to get onto the instance, so I could remove the inbound SSH rule and avoid running a bastion host.

I considered a separate EBS volume to keep build files between instances. The runner didn’t hold anything I needed to keep, so I went with an encrypted 30 GiB gp3 root volume that’s deleted with the instance. My [user data](infra/runner/runner-user-data.sh) reinstalls the tools at boot. I made the instance wait for the routes, outbound rules and IAM permissions the script needs.

I didn’t want to supply a new registration token every time I rebuilt it. I stored a fine-grained GitHub personal access token scoped to this repo in Secrets Manager. The script checks the runner archive’s SHA-256 checksum, uses the personal access token to request a fresh registration token and installs the runner as a systemd service. I gave the runner its own Linux user with access to Docker.

I gave the instance access to that one secret with `enable_runner_bootstrap=true`. Once the runner was online I applied again with it set to `false`. This second apply matters because a job running on the instance could otherwise use its role to read the token. I kept the repo private whilst using the self-hosted runner. Only trusted jobs should have access to that machine.

</details>

<details>
<summary>Which permissions belonged to GitHub, EC2 and ECS?</summary>

I configured the [OIDC provider](infra/bootstrap/oidc.tf) for AWS STS. In the trust policies, I tied the ECR and Terraform roles to `main` and each deploy role to its GitHub environment.

| Identity | What I used it for |
| --- | --- |
| EC2 instance profile | Session Manager and temporary access to the runner registration secret |
| CI role | Authenticate to ECR and push to the ExactaPrep repository |
| Dev and prod deployment roles | Read task definitions, register a revision and update the relevant service |
| Terraform Plan role | Inspect resources, read state and manage the lock files |
| Terraform Apply and Destroy role | Change infrastructure and write state. I limited S3 object deletion to the lock files. |
| [ECS execution role](infra/modules/iam/main.tf) | Let ECS pull the image and send container logs to CloudWatch |

I restricted `iam:PassRole` on each deploy role to that environment’s execution role and the ECS tasks service. The workflow passes the role to ECS. The Flask code itself doesn’t call AWS, so I didn’t give it a task role.

Even though the app runs on Fargate, the Terraform role still needs EC2 permissions to create the VPC, subnets and security groups. When I hit a permissions error, I checked which action was missing before updating the policy. I didn’t give the workflow `AdministratorAccess`. I restricted the role’s Route 53 changes to A records for my two subdomains and limited which managed policy it could attach to the ECS execution roles.

</details>

### What I let the Terraform workflows do

On a pull request that changes `infra/` or the [Plan workflow](.github/workflows/terraform-plan.yml), I run formatting checks, validation, TFLint and Checkov. Both dev and prod use the shared modules, so I want to see both results even if one fails. Those checks run without AWS credentials.

I kept the AWS-backed plan, apply and destroy operations manual on `main`. I select the environment each time. For Destroy, I also have to tick **Confirm destruction** before the job will run.

<details>
<summary>What happens between Plan, Apply and Destroy</summary>

- **Plan** checks formatting across `infra/`, then runs the dev and prod matrix with `fail-fast: false` and `terraform init -backend=false` for the static checks. Only a manual run on `main` continues to an AWS plan for the environment I selected.
- **Apply** creates a fresh plan and applies that saved plan in the same job. It doesn’t reuse the file from a previous Plan run.
- **Destroy** checks the branch and confirmation input, displays a destroy plan and proceeds without a second prompt. Only dev and prod are selectable. The runner and bootstrap are separate.

My local `.tfvars` files stay out of Git. I used `TF_VAR_` environment variables in Actions. At first I stored the image URI and permitted dev IP as environment secrets. The Terraform jobs don’t select a GitHub environment, so they couldn’t read them. I moved those values to repository secrets.

</details>

## Pipeline screenshots

These are individual runs from different stages of the project. The apply and destroy runs were for dev, before I added WAF.

| Workflow | Trigger | Successful run |
| --- | --- | --- |
| [CI](.github/workflows/ci.yml) | Push to `main` | [#3 · 1m 28s](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52635457953) |
| [CD](.github/workflows/cd.yml) | Successful CI on `main` | [#3 · 6m 48s](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52635691553) |
| [Terraform Plan](.github/workflows/terraform-plan.yml) | Infrastructure PRs run checks for both environments. Manual runs on `main` also plan against AWS. | [#6 · 1m 07s](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/53128236161) |
| [Terraform Apply](.github/workflows/terraform-apply.yml) | Manual on `main`. Select an environment. | [#5 · 33 resources added](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52879097534) |
| [Terraform Destroy](.github/workflows/terraform-destroy.yml) | Manual on `main`. Select an environment and confirm destruction. | [#2 · 33 resources destroyed](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52881963807) |

<details>
<summary>Application CI and CD</summary>

![Successful build and deployment of the My Recipes and Favourites update](docs/screenshots/feature-release.png)

An [earlier CD run](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52625334360) shows the order of the two deployment jobs.

![Successful deploy-dev and deploy-prod jobs in run 2](docs/screenshots/deploy-jobs.png)

</details>

<details>
<summary>Terraform Plan, Apply and Destroy</summary>

**Plan** ran the checks for dev and prod, then planned against dev.

![Successful Terraform Plan matrix and AWS plan](docs/screenshots/terraform-plan.png)

**Apply** created a fresh plan and applied the saved file.

![Successful Terraform Apply on dev](docs/screenshots/terraform-apply.png)

**Destroy** removed the dev resources. The runner and bootstrap had separate state.

![Successful Terraform Destroy on dev](docs/screenshots/terraform-destroy.png)

</details>

<details>
<summary>Self-hosted runner and AWS OIDC tests</summary>

I tested the [runner](.github/workflows/test-runner.yml) and [OIDC authentication](.github/workflows/oidc-test.yml) separately before putting the app through CI.

![Test Self-Hosted Runner run 1 passed](docs/screenshots/runner.png)

![Test AWS OIDC Authentication run 4 passed](docs/screenshots/oidc.png)

</details>

## What went wrong

### ECS deployed the app but I couldn’t reach it

My first thought was that I’d only allowed my own IP through the dev ALB. Then I looked at the actual error.

![Development smoke test failing because curl could not resolve dev.exactaprep.click](docs/screenshots/dns-failure.png)

The request hadn’t even reached the ALB. I checked DNS from my machine and the runner. Public resolvers returned `NXDOMAIN`, but when I queried the Route 53 nameserver directly, it returned the ALB addresses.

I’d missed the domain verification email and the domain was on `clientHold`. I verified the email, waited for the domain to become active and checked DNS again from both machines. The dev smoke test then passed.

<details>
<summary>See the successful rerun after I verified the domain</summary>

![CD run 1 succeeding on the second attempt after the DNS fix](docs/screenshots/dns-retest.png)

</details>

### Grype blocked my image

I’d pinned both Docker Hardened Images by digest in my [multi-stage Dockerfile](Dockerfile). So even though newer images were available, rebuilding still pulled the same versions.

[Grype flagged 14 High findings with fixes available](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52325100063). I [updated both digests](https://github.com/MHassanAli9511/ecs-project-exactaprep/commit/0f65e557135966fc196f89ca2e7726a37785294f), rebuilt locally and reran the scan. The [next build passed](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/52345424176) with the same threshold. The `--only-fixed` flag matters here. Findings without an available fix can still exist.

<details>
<summary>See the Grype failure</summary>

![Grype stopped the build at the configured severity threshold](docs/screenshots/grype.png)

</details>

<details>
<summary>Why the first build failed before it even got to Grype</summary>

My local machine was logged in to `dhi.io`. The runner wasn’t. I added a login step before Buildx and supplied the Docker username and token through GitHub Actions secrets.

Earlier on I’d scanned my local image with Trivy and Docker Scout. Trivy reported 134 findings, including 24 High and no Critical. When I filtered Scout’s results for High and Critical findings with fixes, three High findings remained. I checked the affected packages against the available base images. At that point I couldn’t show the newer image fixed my findings, so I left the digests alone.

Those were separate scans. When I changed the digests later on, I used the same Grype command before and after so I could tell whether I’d resolved the failure in CI.

</details>

<details>
<summary>Why EC2 was running but GitHub couldn’t see my runner</summary>

I checked the cloud-init logs through Session Manager. I’d indented the user data in Terraform and left spaces before the shebang. I moved the script into [its own file](infra/runner/runner-user-data.sh) so the first line started exactly where it should.

The next time I rebuilt the instance, GitHub still had an offline runner with the same name. I added `--replace` to registration. Updating user data on the existing instance didn’t rerun the first-boot installation, so I recreated the instance and checked the service and registration again.

I tested OIDC separately. I’d used the Terraform resource label as if it were the role name in AWS. Terraform had generated a different name, so the ARN in the workflow didn’t match. I set the role name explicitly and checked the assumed identity with `aws sts get-caller-identity`.

</details>

<details>
<summary>What Terraform needed to know before starting ECS</summary>

I’d typed the CloudWatch log group name into the task definition. The strings matched, but Terraform had no way of knowing it needed to create the log group first. I changed it to reference `aws_cloudwatch_log_group.ecs_task_lg.name` directly.

Other dependencies were less obvious. Having a target group ARN doesn’t tell Terraform that a listener is ready, or that the tasks can pull an image. I used `depends_on` for the [ECS module](infra/prod/main.tf) to wait for the ALB, IAM, endpoint and security modules.

</details>

## What I changed after the security review

My first Checkov scan reported **19 failed checks in dev and 20 in prod**. I went through them individually. I cleared the rules on the default VPC security group, added descriptions to the seven rules on my dedicated groups and configured the ALB to drop invalid headers.

My security groups could restrict access to a port, but they couldn’t tell me what was in a request coming through on 443. I decided it was worth the extra cost to inspect those requests before they reached the app. I added [AWS WAF](infra/modules/alb/waf.tf) with the Common and Known Bad Inputs managed rule groups.

I made the root filesystem read-only in the [task definition](infra/modules/ecs/main.tf) to limit what a process could change inside the container. Gunicorn still needed somewhere to write its worker heartbeat files, so I mounted a writable volume at `/tmp`. Locally, `docker inspect` confirmed the read-only setting and `/health` returned `{"status":"ok"}`.

[Plan #6](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/53128236161) checked both configurations and planned against dev. The successful AWS deployments shown above predate the final WAF and filesystem changes. I still need to check the live WAF rules on the ALB, confirm the security group attachments and verify that Gunicorn can write to `/tmp` on Fargate.

<details>
<summary>Why I kept 12 Checkov exceptions in each environment</summary>

| Checkov in Terraform Plan #6 | Passed | Failed | Skipped |
| --- | ---: | ---: | ---: |
| [Dev](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/53128236161/job/164518626290) | 93 | 0 | 12 |
| [Prod](https://github.com/MHassanAli9511/ecs-project-exactaprep/actions/runs/53128236161/job/164518626534) | 97 | 0 | 12 |

I documented each exception against its resource. A new failure still stops the workflow.

| Decision | Why I kept it and what I gave up |
| --- | --- |
| [Keep HTTP open on port 80](infra/modules/security/main.tf) | Checkov flagged public HTTP in prod. I kept the listener so an old HTTP link gets a `301` to HTTPS. That first request is still unencrypted. The HTTPS listener supports TLS 1.2 and 1.3. |
| [Leave ALB deletion protection off](infra/modules/alb/main.tf) | I wanted to demonstrate a full teardown through the destroy workflow. I accepted the risk of accidental deletion. |
| Defer ALB access logs, VPC Flow Logs and full WAF logs | Each needed a destination and additional permissions. WAF metrics and samples help, but I could miss a request that never reached the app or a rejected connection to an endpoint. |
| [Keep standard ECS metrics and CloudWatch Logs](infra/modules/ecs/main.tf) | I deferred Container Insights and kept the default log encryption. I didn’t need to manage my own KMS key. I kept logs for 7 days in dev and 30 in prod. Destroying the log group removes them sooner. |
| Review three security group attachment warnings | I traced the IDs through the module outputs to the ALB, ECS service and interface endpoints. Checkov still flagged all three as unattached. |
| Review the [WAF association](infra/modules/alb/waf.tf) | Adding Known Bad Inputs resolved one Log4j check. The ALB check persisted. I documented it as a suspected false positive because I couldn’t confirm the cause. |

</details>

## Project structure

| Path | Purpose |
| --- | --- |
| [app.py](app.py), [catalogue.py](catalogue.py), [portions.py](portions.py) | Flask routes, recipe validation and ingredient scaling |
| [data](data/), [templates](templates/), [static](static/), [tests](tests/) | Catalogue, Jinja templates, images, JavaScript, CSS and tests |
| [Dockerfile](Dockerfile), [.dockerignore](.dockerignore) | Python 3.12 builder and non-root runtime, with dependencies copied across in `/opt/venv` |
| [infra/bootstrap](infra/bootstrap/) | Versioned, encrypted S3 state bucket, GitHub OIDC provider and workflow roles |
| [infra/modules](infra/modules/) | VPC, subnets, routing, security groups, endpoints, IAM, ALB, ECS and Route 53 |
| [infra/dev](infra/dev/), [infra/prod](infra/prod/), [infra/runner](infra/runner/) | Separate Terraform configurations and state keys |
| [.github/workflows](.github/workflows/) | Application, infrastructure and diagnostic workflows |

## Local setup

From Linux or WSL with Git, Docker and access to Docker Hardened Images, run the following.

```bash
git clone https://github.com/MHassanAli9511/ecs-project-exactaprep.git
cd ecs-project-exactaprep
docker login dhi.io
docker build -t exactaprep:local .
docker run --rm -d --name exactaprep --read-only \
  -p 127.0.0.1:8000:8000 exactaprep:local
curl -fsS --retry 5 --retry-connrefused http://127.0.0.1:8000/health
```

You should get `{"status":"ok"}`. Open [ExactaPrep locally](http://127.0.0.1:8000/), find **Lemon and Herb Chickpea Salad** and change the servings from four to six. The chickpeas should change from 480 g to 720 g. Run `docker stop exactaprep` when you’re done.

<details>
<summary>Run the tests and start Flask without Docker</summary>

From the repo root, use Python 3.12 with venv support.

```bash
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
python -m pip check
python -m pytest -q
python -m flask --app 'app:create_app()' run
```

Open [the Flask development server](http://127.0.0.1:5000/). To check My Recipes and Favourites separately, stop Flask, run `python tests/browser_check.py` and open [the browser checks](http://127.0.0.1:5147/check) in a fresh private window.

</details>

## Deploy to AWS

Follow the [AWS setup and teardown guide](docs/aws-setup.md) to reproduce this in your own account. The repo uses `eu-north-1`. You’ll need a Route 53 public hosted zone, issued ACM certificates and a private ECR repository before bringing up the environments.

Start by creating the state bucket and IAM roles, then push a seed image to ECR. Register the runner, configure the repository secrets and run Plan and Apply for dev before repeating them for prod. To take an environment down, select it in Terraform Destroy and confirm destruction.

## What I’d change next

Given more time, there are a few things I’d like to improve.

- **Modularise my workflows.** There’s quite a bit of repetition in my CI/CD pipelines, particularly when deploying to dev and prod. I’d look into creating reusable workflows and composite actions to make them easier to maintain.

- **Improve monitoring and logging.** During my security review, I deferred implementing VPC Flow Logs due to time constraints. I’d revisit this alongside ALB access logs and WAF logging to give me more visibility when troubleshooting.

- **Improve the functionality of ExactaPrep.** I’d like to spend more time developing the application itself, expanding its existing features and making it more useful as a meal prep companion.

---

\* I used AI to help with the runner’s [user data](infra/runner/runner-user-data.sh) and troubleshooting. The two diagnostic workflows for the [runner](.github/workflows/test-runner.yml) and [OIDC](.github/workflows/oidc-test.yml) were AI-generated, as were the [task definition comparison in CD](.github/workflows/cd.yml) and the [recipe images](data/image-credits.json).
