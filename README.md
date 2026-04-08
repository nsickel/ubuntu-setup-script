# Ubuntu Setup Script

Installs a standard dev toolset on a fresh Ubuntu machine. Skips any tool already installed.

## Tools installed

| Tool | Method |
|------|--------|
| git | apt |
| jq | apt |
| Python 3 (latest) | apt (deadsnakes PPA) |
| pip3 | apt |
| Docker + Docker Compose | Official Docker apt repo |
| Terraform | HashiCorp apt repo |
| AWS CLI | Official installer |
| Node.js LTS | NodeSource apt repo |
| Claude Code | npm |

## Usage

```bash
sudo bash setup.sh
```

Run it again at any time — already-installed tools are skipped.
