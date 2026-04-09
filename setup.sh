#!/usr/bin/env bash
set -uo pipefail

# ─────────────────────────────────────────────
# Ubuntu Dev Setup Script
# Installs: git, jq, wget, htop, conky, python3,
#   pip, docker, docker compose, kubectl, helm,
#   k9s, terraform, aws cli, node.js lts,
#   firefox, google chrome, claude code
# Skips any tool already installed.
# Continues on failure and reports in summary.
# ─────────────────────────────────────────────

if [[ $EUID -ne 0 ]]; then
  echo "[INFO] Not running as root. Re-executing with sudo..."
  exec sudo bash "$0" "$@"
fi

is_installed() { command -v "$1" &>/dev/null; }

# ─── Colors ───────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

# ─── Status tracking ──────────────────────────
declare -a TOOL_NAMES=()
declare -A TOOL_STATUS=()
declare -A TOOL_VERSION=()

do_install() {
  # do_install <name> <check_cmd> <version_cmd> <install_fn>
  local name="$1" check="$2" ver_cmd="$3" fn="$4"
  echo ""
  TOOL_NAMES+=("$name")
  if is_installed "$check"; then
    TOOL_STATUS["$name"]="Skipped"
    TOOL_VERSION["$name"]=$(eval "$ver_cmd" 2>/dev/null || echo "-")
    echo "[SKIP] $name already installed."
  elif ( set -e; "$fn" ); then
    TOOL_STATUS["$name"]="Installed"
    TOOL_VERSION["$name"]=$(eval "$ver_cmd" 2>/dev/null || echo "-")
    echo "[OK] $name installed."
  else
    TOOL_STATUS["$name"]="Failed"
    TOOL_VERSION["$name"]="-"
    echo "[FAIL] $name installation failed — continuing..."
  fi
}

# ─── Base dependencies ────────────────────────
echo ""
echo "==> Updating apt and installing base dependencies..."
apt-get update -qq
apt-get install -y -qq curl gnupg ca-certificates unzip lsb-release software-properties-common apt-transport-https

# ─── Install functions ────────────────────────
install_git()   { apt-get install -y git; }
install_jq()    { apt-get install -y jq; }
install_wget()  { apt-get install -y wget; }
install_htop()  { apt-get install -y htop; }
install_conky() { apt-get install -y conky-all; }

install_python3() {
  add-apt-repository -y ppa:deadsnakes/ppa
  apt-get update -qq
  apt-get install -y python3
}

install_pip3() { apt-get install -y python3-pip; }

install_docker() {
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

install_kubectl() {
  curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.32/deb/Release.key \
    | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
  chmod a+r /etc/apt/keyrings/kubernetes-apt-keyring.gpg
  echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.32/deb/ /" \
    > /etc/apt/sources.list.d/kubernetes.list
  apt-get update -qq
  apt-get install -y kubectl
}

install_helm() {
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
}

install_k9s() {
  local ver
  ver=$(curl -s https://api.github.com/repos/derailed/k9s/releases/latest \
    | grep -oP '"tag_name": "\K[^"]+')
  curl -fsSL "https://github.com/derailed/k9s/releases/download/${ver}/k9s_Linux_amd64.tar.gz" \
    | tar xz -C /usr/local/bin k9s
}

install_terraform() {
  curl -fsSL https://apt.releases.hashicorp.com/gpg \
    | gpg --dearmor -o /etc/apt/keyrings/hashicorp.gpg
  chmod a+r /etc/apt/keyrings/hashicorp.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/hashicorp.gpg] \
    https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
    > /etc/apt/sources.list.d/hashicorp.list
  apt-get update -qq
  apt-get install -y terraform
}

install_aws() {
  local tmp
  tmp=$(mktemp -d)
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "$tmp/awscliv2.zip"
  unzip -q "$tmp/awscliv2.zip" -d "$tmp"
  "$tmp/aws/install"
  rm -rf "$tmp"
}

install_node() {
  curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -
  apt-get install -y nodejs
}

install_firefox() {
  add-apt-repository -y ppa:mozillateam/ppa
  apt-get update -qq
  apt-get install -y firefox
}

install_chrome() {
  local tmp
  tmp=$(mktemp -d)
  curl -fsSL "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" \
    -o "$tmp/chrome.deb"
  apt-get install -y "$tmp/chrome.deb"
  rm -rf "$tmp"
}

install_claude() { npm install -g @anthropic-ai/claude-code; }

# ─── Run installs ─────────────────────────────
do_install "git"       "git"           "git --version | awk '{print \$3}'"                                        install_git
do_install "jq"        "jq"            "jq --version"                                                             install_jq
do_install "wget"      "wget"          "wget --version | head -1 | awk '{print \$3}'"                             install_wget
do_install "htop"      "htop"          "htop --version | awk '{print \$2}'"                                       install_htop
do_install "conky"     "conky"         "conky --version 2>&1 | head -1 | awk '{print \$2}'"                       install_conky
do_install "python3"   "python3"       "python3 --version | awk '{print \$2}'"                                    install_python3
do_install "pip3"      "pip3"          "pip3 --version | awk '{print \$2}'"                                       install_pip3
do_install "docker"    "docker"        "docker --version | awk '{print \$3}' | tr -d ','"                         install_docker
do_install "kubectl"   "kubectl"       "kubectl version --client --short 2>/dev/null | grep -oP 'v[\d.]+' | tr -d 'v'" install_kubectl
do_install "helm"      "helm"          "helm version --short 2>/dev/null | grep -oP 'v[\d.]+' | head -1 | tr -d 'v'" install_helm
do_install "k9s"       "k9s"           "k9s version 2>/dev/null | grep -i 'Version:' | awk '{print \$2}' | tr -d 'v'" install_k9s
do_install "terraform" "terraform"     "terraform --version | head -1 | awk '{print \$2}' | tr -d 'v'"            install_terraform
do_install "aws"       "aws"           "aws --version 2>&1 | awk '{print \$1}' | cut -d'/' -f2"                   install_aws
do_install "node"      "node"          "node --version | tr -d 'v'"                                               install_node
do_install "firefox"   "firefox"       "firefox --version 2>/dev/null | awk '{print \$3}'"                        install_firefox
do_install "chrome"    "google-chrome" "google-chrome --version 2>/dev/null | awk '{print \$3}'"                  install_chrome
do_install "claude"    "claude"        "claude --version 2>/dev/null"                                             install_claude

# ─── Summary table ────────────────────────────
C1=14; C2=20; C3=10

rpt() { local i; for ((i=0; i<$2; i++)); do printf '%s' "$1"; done; }

divider() {
  printf '+'
  rpt '-' $((C1+2))
  printf '+'
  rpt '-' $((C2+2))
  printf '+'
  rpt '-' $((C3+2))
  printf '+\n'
}

table_row() {
  local label="$1" ver="$2" status="$3" color
  case "$status" in
    Installed) color="$GREEN"  ;;
    Skipped)   color="$YELLOW" ;;
    Failed)    color="$RED"    ;;
    *)         color="$NC"     ;;
  esac
  local padded_status
  padded_status=$(printf "%-${C3}s" "$status")
  printf "| %-*s | %-*s | ${color}%s${NC} |\n" "$C1" "$label" "$C2" "$ver" "$padded_status"
}

echo ""
echo ""
printf "${BOLD} Setup Complete${NC}\n"
divider
printf "| %-*s | %-*s | %-*s |\n" "$C1" "Tool" "$C2" "Version" "$C3" "Status"
divider
for tool in "${TOOL_NAMES[@]}"; do
  table_row "$tool" "${TOOL_VERSION[$tool]}" "${TOOL_STATUS[$tool]}"
done
divider
echo ""

# Exit with error if any tool failed
for tool in "${TOOL_NAMES[@]}"; do
  if [[ "${TOOL_STATUS[$tool]}" == "Failed" ]]; then
    exit 1
  fi
done
