# Reproducing the ExactaPrep deployment

[Back to the README](../README.md)

I deployed the app manually first. You can skip that stage and go straight to Terraform. The order matters because Terraform needs a bucket to store its state and ECS needs an image to start its first task.

These steps assume a fresh account or sandbox in `eu-north-1`, a private copy of the repo with a `main` branch and a domain you control. Run the commands in Bash from the repository root. Use your own AWS credentials locally. The workflows use temporary AWS credentials through OIDC.

**Costs** apply whilst the infrastructure is running, including the load balancers, interface endpoints, WAF, Fargate tasks, EC2 runner and NAT gateway. The [teardown steps](#teardown) explain what survives the destroy workflow.

## 1. Prepare your account and repo

You’ll need Git, Docker with Buildx, access to `dhi.io`, AWS CLI v2, curl, Grype and Terraform 1.10 or later. The Terraform workflows pin 1.16.5. Use an account where you can manage the resources in [bootstrap](../infra/bootstrap/), [runner](../infra/runner/) and the [shared modules](../infra/modules/).

1. Keep application CI and CD disabled during setup. Use a private copy for the persistent runner and restrict who can change workflows or push to `main`. Don’t let untrusted pull requests run on this machine.
2. Check the target account with `aws sts get-caller-identity`. Create or use a public Route 53 hosted zone and check the domain is delegated to its nameservers. Verify the domain registration email.
3. Request two public ACM certificates in `eu-north-1`, one for `dev.<your-domain>` and one for `tm.<your-domain>`. Create the ACM validation CNAMEs in Route 53 and wait for both certificates to show `ISSUED`. Leave the validation records in place. Terraform creates the separate A aliases to the load balancers.
4. Create GitHub environments called `dev` and `prod` in your copy. Limit deployment branches to `main`. Check that the GitHub OIDC provider, IAM role names, runner name, ECR repository and bucket names won’t conflict with resources you already manage. If the account already has the GitHub OIDC provider, reuse it in bootstrap instead of trying to create a second one.

### Values to change before applying

The Terraform variables don’t cover every account-specific value. I’ve included the locations below so you can see what to change in your copy.

| Location | Update |
| --- | --- |
| [Bucket](../infra/bootstrap/main.tf), all four `backend.tf` files and [IAM policies](../infra/bootstrap/iam.tf) | Replace `exactaprep-ecs-bucket` with one globally unique bucket name throughout. Keep the four state keys distinct. The runner key is spelt `runnner/terraform.tfstate` in the repo. |
| [IAM policies](../infra/bootstrap/iam.tf) | Replace my account ID, hosted zone ID and permitted DNS record names. Match the OIDC `sub` conditions to your repo’s exact subject format, including numeric IDs where present. Keep the branch condition for ECR and Terraform, and environment conditions for dev and prod. |
| [Workflows](../.github/workflows/) | Change account IDs in role ARNs and ECR URLs, both CD smoke-test domains and the domain and hosted zone values in all three Terraform workflows. |
| [Runner user data](../infra/runner/runner-user-data.sh) | Change both GitHub URLs to your owner and repository. Check the pinned runner archive and matching checksum together. |
| [Runner instance](../infra/runner/main.tf) | Check the AMI is available in Stockholm and supports the Ubuntu x86-64 user data. Keep the secret name in sync with the script. |

Keep workflows disabled whilst you push these changes to your private copy. Check what still matches with the command below. Only references you deliberately kept should remain.

```bash
git grep -nE 'MHassanAli9511|exactaprep[.]click|exactaprep-ecs-bucket|hostedzone/|[0-9]{12}' -- infra .github/workflows
```

## 2. Create the backend and workflow roles

The bootstrap root uses the same S3 bucket it creates. On the **first run in a fresh checkout only**, move the backend file out of Terraform’s view so the initial apply uses local state. Don’t do this against an existing remote deployment.

```bash
(
  set -e
  cd infra/bootstrap
  mv backend.tf backend.tf.disabled
  trap 'mv backend.tf.disabled backend.tf' EXIT
  terraform init
  terraform plan -out=tfplan
  terraform apply tfplan
)
```

After a successful apply, migrate the local bootstrap state to the newly created bucket. Confirm the copy when prompted.

```bash
terraform -chdir=infra/bootstrap init -migrate-state
terraform -chdir=infra/bootstrap state list
terraform -chdir=infra/bootstrap plan
```

Check the bucket is versioned, encrypted and blocks public access. The follow-up plan should show no changes. Keep state, plans and credentials out of Git. If the first apply was interrupted, preserve the local state and resolve the partial creation before migrating.

## 3. Publish the first image

The private ECR repo sits outside the dev and prod stacks. Create it once if it doesn’t already exist. I used immutable tags. For this first build use a unique seed tag so CI can still publish the full commit SHA later.

```bash
export AWS_REGION=eu-north-1
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGISTRY="$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
IMAGE="$REGISTRY/exactaprep:seed-$(git rev-parse --short HEAD)"

aws ecr create-repository --repository-name exactaprep \
  --image-tag-mutability IMMUTABLE \
  --image-scanning-configuration scanOnPush=true --region "$AWS_REGION"
docker login dhi.io
aws ecr get-login-password --region "$AWS_REGION" | \
  docker login --username AWS --password-stdin "$REGISTRY"
docker buildx build --platform linux/amd64 --load -t "$IMAGE" .
docker run --rm -d --name exactaprep-seed --read-only \
  -p 127.0.0.1:8000:8000 "$IMAGE"
curl -fsS --retry 5 --retry-connrefused http://127.0.0.1:8000/health
docker stop exactaprep-seed
```

Once you’ve checked the response, scan with Grype using the CI threshold. If Grype blocks the image, review the findings and rebuild before pushing.

```bash
grype "$IMAGE" --fail-on high --only-fixed && docker push "$IMAGE"
printf '%s\n' "$IMAGE"
```

Keep the full image URI for `EXACTAPREP_IMAGE`. Make sure this tag remains available for future rebuilds of either environment.

## 4. Bring up the runner

Create a fine-grained GitHub token scoped to your private copy with repository Administration read and write access for runner registration. Store the raw token as the plaintext secret value in AWS Secrets Manager under `exactaprep/github-pat` in `eu-north-1`. The script reads `SecretString` directly. Don’t wrap the value in JSON or put it in a Terraform variable.

```bash
terraform -chdir=infra/runner init
terraform -chdir=infra/runner apply \
  -var='ssh_allowed_cidrs=[]' -var='enable_runner_bootstrap=true'
```

The SSH variable is still declared. An empty list is enough because the runner uses Session Manager. Wait for `exactaprep-runner` to show as online in GitHub Actions with the `ecs-deploy` label. Check the service and cloud-init logs through Session Manager if registration fails.

Remove temporary access to the secret once registration succeeds. Review the plan before confirming.

```bash
terraform -chdir=infra/runner apply \
  -var='ssh_allowed_cidrs=[]' -var='enable_runner_bootstrap=false'
terraform -chdir=infra/runner state show aws_eip.runner-ngw
```

Take the NAT gateway’s Elastic IP from `public_ip` and append `/32` for the dev allowlist. Repeat registration with a valid token if you replace the instance. Update the allowlist if the Elastic IP changes.

## 5. Configure GitHub Actions

Add these as **repository secrets**. The Terraform jobs don’t select a GitHub environment, so they can’t see secrets saved only under dev or prod.

| Secret | Value |
| --- | --- |
| `DOCKER_USERNAME` | Docker username for the hardened base images |
| `DOCKER_TOKEN` | Docker token with access to those images |
| `EXACTAPREP_IMAGE` | Full ECR image URI from step 3, including the seed tag |
| `ALLOWED_IP` | Runner NAT Elastic IP as a single IPv4 CIDR for dev |

Run **Test Self-Hosted Runner** and **Test AWS OIDC Authentication** manually from `main`. The first checks the runner and installed tools. The second assumes the ECR role and calls STS to confirm the AWS identity.

## 6. Provision dev, then prod

1. Run **exactaprep-terraform-plan** on `main` and select `dev`. Both environments go through formatting, validation, TFLint and Checkov. Only the selected environment gets an AWS-backed plan.
2. Review the planned resources. Run **exactaprep-terraform-apply** for `dev`. It creates a new plan and applies it within that job. It doesn’t reuse the earlier workflow’s plan.
3. Wait for one healthy target in dev. From the runner, check the dev domain over HTTPS. A request from your laptop may be blocked by the dev allowlist.
4. Repeat Plan and Apply for `prod`. Check for two healthy targets, tasks without public IPs and a CloudWatch log stream for each running task. Verify the ALB’s WAF association and both managed rule groups.
5. From a machine allowed to reach the relevant ALB, substitute your domain below.

```bash
DOMAIN=tm.example.com
curl -I "http://$DOMAIN/"
curl -fsS "https://$DOMAIN/health"
curl -fsS "https://$DOMAIN/" -o /dev/null
```

Expect a `301` redirect to HTTPS, then `{"status":"ok"}` from the health endpoint. Open the site in a browser and test a recipe.

## 7. Release an update

Enable **exactaprep-ci** and **exactaprep-cd** once both services exist. Merge a small, tested change into `main`. Every push to that branch triggers CI, including documentation changes. Use a fresh commit for a new image tag.

Check the full SHA in ECR and both CD jobs. Compare the expected and current task definition ARNs within each environment. Confirm the dev smoke tests finish before prod starts, then verify the changed feature in the browser.

### Updating the task definition itself

The steps above cover an image change. The ECS service ignores Terraform changes to `task_definition` after creation, and CD reads the active revision. If you change task settings such as the `/tmp` mount, compare the new revision with the active one, including the image tag. A fresh Terraform revision may refer to the seed image. Roll out the intended settings with the correct image in dev first, then check the active revision, target health and logs before repeating in prod.

## Teardown

1. Pause application deployments and wait for active jobs to finish. Review the account, branch and environment before destroying anything.
2. Run **exactaprep-terraform-destroy** on `main` separately for each environment you want to remove. Tick **Confirm destruction**. The workflow displays a destroy plan and then runs destroy automatically with no second prompt.
3. To retire the runner, remove its GitHub registration, then run the following from the repo root and review the proposed deletions.

```bash
terraform -chdir=infra/runner destroy \
  -var='ssh_allowed_cidrs=[]' -var='enable_runner_bootstrap=false'
```

Check that the NAT gateway, Elastic IP, EC2 instance, load balancers and interface endpoints have gone. The shared bootstrap resources, ECR images, Secrets Manager secret, certificates, hosted zone and domain have their own lifecycle. Revoke any token you no longer need. Keep the remote state bucket until all dependent stacks are gone and you’ve decided what state history to retain.
