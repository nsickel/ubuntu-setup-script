#!/usr/bin/env bash
set -euo pipefail

# ─────────────────────────────────────────────
# Ubuntu Dev Setup Script
# Installs: git, jq, python3, pip, docker,
#   docker compose, terraform, aws cli,
#   node.js lts, claude code
# Skips any tool already installed.
# ─────────────────────────────────────────────

# Re-run as root if needed
if [[ $EUID -ne 0 ]]; then
  echo "[INFO] Not running as root. Re-executing with sudo..."
  exec sudo bash "$0" "$@"
fi

is_installed() { command -v "$1" &>/dev/null; }

repo_exists() { [[ -f "/etc/apt/sources.list.d/$1" ]]; }

print_skip() { echo "[SKIP] $1 is already installed."; }
print_install() { echo "[INSTALL] Installing $1..."; }
print_done() { echo "[OK] $1 installed."; }

# ─── Base dependencies ────────────────────────
echo ""
echo "==> Updating apt and installing base dependencies..."
apt-get update -qq
apt-get install -y -qq curl gnupg ca-certificates unzip lsb-release software-properties-common apt-transport-https

# ─── git ─────────────────────────────────────
echo ""
if is_installed git; then
  print_skip "git"
else
  print_install "git"
  apt-get install -y git
  print_done "git"
fi

# ─── jq ──────────────────────────────────────
echo ""
if is_installed jq; then
  print_skip "jq"
else
  print_install "jq"
  apt-get install -y jq
  print_done "jq"
fi

# ─── Python 3 (latest via deadsnakes PPA) ────
echo ""
if is_installed python3; then
  print_skip "python3"
else
  print_install "python3"
  add-apt-repository -y ppa:deadsnakes/ppa
  apt-get update -qq
  apt-get install -y python3
  print_done "python3"
fi

# ─── pip ─────────────────────────────────────
echo ""
if is_installed pip3; then
  print_skip "pip3"
else
  print_install "pip3"
  apt-get install -y python3-pip
  print_done "pip3"
fi

# ─── Docker + Docker Compose ─────────────────
echo ""
if is_installed docker; then
  print_skip "docker"
else
  print_install "docker + docker compose"
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg

  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu \
    $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list

  apt-get update -qq
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  print_done "docker + docker compose"
fi

# ─── Terraform ───────────────────────────────
echo ""
if is_installed terraform; then
  print_skip "terraform"
else
  print_install "terraform"
  curl -fsSL https://apt.releases.hashicorp.com/gpg \
    | gpg --dearmor -o /etc/apt/keyrings/hashicorp.gpg
  chmod a+r /etc/apt/keyrings/hashicorp.gpg

  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/hashicorp.gpg] \
    https://apt.releases.hashicorp.com \
    $(lsb_release -cs) main" \
    > /etc/apt/sources.list.d/hashicorp.list

  apt-get update -qq
  apt-get install -y terraform
  print_done "terraform"
fi

# ─── AWS CLI ─────────────────────────────────
echo ""
if is_installed aws; then
  print_skip "aws cli"
else
  print_install "aws cli"
  TMPDIR=$(mktemp -d)
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "$TMPDIR/awscliv2.zip"
  unzip -q "$TMPDIR/awscliv2.zip" -d "$TMPDIR"
  "$TMPDIR/aws/install"
  rm -rf "$TMPDIR"
  print_done "aws cli"
fi

# ─── Node.js LTS ─────────────────────────────
echo ""
if is_installed node; then
  print_skip "node.js"
else
  print_install "node.js LTS"
  curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -
  apt-get install -y nodejs
  print_done "node.js LTS"
fi

# ─── Claude Code ─────────────────────────────
echo ""
if is_installed claude; then
  print_skip "claude code"
else
  print_install "claude code"
  npm install -g @anthropic-ai/claude-code
  print_done "claude code"
fi

# ─── Summary ─────────────────────────────────
echo ""
echo "=============================="
echo " Setup complete! Versions:"
echo "=============================="
git --version
jq --version
python3 --version
pip3 --version 2>/dev/null || pip --version
node --version
docker --version
docker compose version
terraform --version | head -1
aws --version
claude --version 2>/dev/null || echo "claude: installed (run 'claude' to verify)"
echo "=============================="
