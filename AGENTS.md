# Homelab Repository Instructions

This repository is the single source of truth for Nabhan's personal home lab infrastructure (`caddy/` reverse proxy configs and `stacks/` Docker Compose definitions).

For full architecture, IP/VM allocation, placement rules, Caddy/Cloudflare conventions, and deployment procedures, read:
- `.agents/skills/homelab/SKILL.md`

## Golden Rules

1. **Never commit secrets or runtime data**: API tokens, `.env`, and `stacks/**/data/` must remain untracked (see `.gitignore`).
2. **One site = one Caddy file**: Add new subdomains as `caddy/sites/<name>.caddy` importing `cf_tls`. Never edit `pve.caddy` or `router.caddy` when adding unrelated apps.
3. **One app = one stack folder**: Keep each `apps` service isolated under `stacks/<app>/compose.yml` with its own database container if needed.
4. **Private by default**: All `*.nabhan.my.id` homelab services use Cloudflare **DNS Only** (`A` → `192.168.50.5`) and are reachable only on LAN or via Tailscale (`CT 104`). Only use Cloudflare Tunnel when explicitly requested to expose a service publicly.
5. **Respect hardware limits**: Host SSD is 256 GB NVMe (`local-lvm` ~141 GB thin-provisioned). Do not propose heavy media/photo storage (Immich/Jellyfin) unless a second NVMe drive has been added.
