# Homelab (`nabhan.my.id`)

Lightweight Infrastructure-as-Code repository for Nabhan's personal home lab on **GMKtec K8 Plus (32 GB DDR5, 256 GB NVMe)** + **ASUS RT-BE50**.

## Network Map (`192.168.50.0/24`)

| IP | Proxmox ID | SSH Alias | Role |
|---|---|---|---|
| `192.168.50.1` | — | `ssh router` | ASUS RT-BE50 (Gateway, DHCP `.51–.254`, DNS `1.1.1.1`) |
| `192.168.50.2` | Host | `ssh pve` | Proxmox VE 9.3 (`pve.nabhan.my.id`) |
| `192.168.50.3` | — | — | PS5 (Manual IP) |
| `192.168.50.4` | CT `104` | `pct enter 104` | `vpn-tailscale` — Tailscale Subnet Router (`192.168.50.0/24`) |
| `192.168.50.5` | CT `105` | `pct enter 105` | `proxy-caddy` — Reverse Proxy + Cloudflare DNS-01 HTTPS |
| `192.168.50.6` | VM `106` | `ssh dev` | `devapps` — Coding & dev workspace (`8 vCPU`, `12 GB`, `100 GB`) |
| `192.168.50.7` | VM `107` | `ssh apps` | `apps` — Always-on 24/7 Docker stacks (`4 vCPU`, `8 GB`, `60 GB`) |

## Repository Layout

- `caddy/` — Root `Caddyfile` + per-site configs in `caddy/sites/*.caddy`
- `stacks/` — Docker Compose stacks for VM `apps` (one directory per app)
- `.agents/skills/homelab/SKILL.md` — Cross-agent skill (Antigravity, Codex, Claude Code)
- `deploy.sh` — Deploy Caddy configs and Docker stacks via SSH/rsync
- `link-skills.sh` — Symlink global skill into `~/.gemini`, `~/.codex`, `~/.agents`, `~/.claude`

## Quick Usage

```bash
# 1. Link the global homelab skill for all coding agents
./link-skills.sh

# 2. Deploy per-site Caddy configs to CT 105 and reload
./deploy.sh caddy

# 3. Deploy Docker stacks to VM apps (single stack or all)
./deploy.sh apps homepage
./deploy.sh apps all
```
