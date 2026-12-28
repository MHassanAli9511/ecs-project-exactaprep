#!/bin/bash
set -euo pipefail

# Update package repositories
apt-get update

  # Install Docker and additional tooling
apt-get install -y docker.io git curl unzip jq ca-certificates

  # Enable and start Docker
systemctl enable --now docker

  # Install AWS CLI
cd /tmp
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip
unzip -q awscliv2.zip
./aws/install

# Install pinned Grype version
curl -sSfL https://get.anchore.io/grype | sh -s -- -b /usr/local/bin v0.124.0

# Verify installed version
grype version


  # Create a dedicated non-root runner user
useradd --create-home --shell /bin/bash runner

  # Allow the runner user to interact with Docker
usermod -aG docker runner

  # Create the runner installation directory
mkdir -p /home/runner/actions-runner
cd /home/runner/actions-runner

  # Download the GitHub Actions runner
curl -fL -o actions-runner-linux-x64-2.338.2.tar.gz \
 https://github.com/actions/runner/releases/download/v2.338.2/actions-runner-linux-x64-2.338.2.tar.gz

  # Verify the SHA-256 checksum
echo "baebf204307bac6193480852732f0aba2ae97b6c5597c244f4d5558390147c40  actions-runner-linux-x64-2.338.2.tar.gz" | sha256sum -c -

  # Extract the runner
tar xzf actions-runner-linux-x64-2.338.2.tar.gz

  # Install runner dependencies
./bin/installdependencies.sh

  # Give the runner user ownership of the directory
chown -R runner:runner /home/runner/actions-runner

# Retrieve the GitHub Personal Access Token from Secrets Manager
GITHUB_PAT=$(aws secretsmanager get-secret-value \
 --secret-id exactaprep/github-pat \
 --region eu-north-1 \
 --query SecretString \
 --output text)

# Requesting a registration token from GitHub using the Personal Access Token
RUNNER_TOKEN=$(curl -fsSL -X POST \
 -H "Authorization: Bearer $GITHUB_PAT" \
 -H "Accept: application/vnd.github+json" \
 https://api.github.com/repos/MHassanAli9511/ecs-project-exactaprep/actions/runners/registration-token \
 | jq -er '.token')
  
  
  # Register the runner with GitHub
runuser -u runner -- ./config.sh \
    --url https://github.com/MHassanAli9511/ecs-project-exactaprep \
    --token "$RUNNER_TOKEN" \
    --name "exactaprep-runner" \
    --replace \
    --labels "self-hosted,ecs-deploy" \
    --work "_work" \
    --unattended

unset RUNNER_TOKEN
unset GITHUB_PAT

  # Install the runner as a systemd service
./svc.sh install runner

  # Start the runner service
./svc.sh start

  # Check the runner status
./svc.sh status
