---
name: homelab
description: >-
  Architecture, network map, placement rules, Caddy per-site reverse proxy, and
  deployment runbook for Nabhan's personal Proxmox home lab (GMKtec K8 Plus +
  ASUS RT-BE50 + nabhan.my.id). Use whenever the user asks to deploy, design,
  troubleshoot, monitor, or decide where to host a project, database, container,
  subdomain, or service on their home lab.
---

# Nabhan's Home Lab Architecture & Runbook

Source of truth repo on macOS: `/Users/nabhan/Work/homelab`

## 1. Hardware & Device Ecosystem

- **Home Lab Server (24/7):** GMKtec NucBox K8 Plus — AMD Ryzen 7 8845HS (8C/16T), 32 GB DDR5 (1 GB UMA VRAM → ~30 GiB usable), 256 GB NVMe (`ext4` + `LVM-Thin`, `local` ~69 GB, `local-lvm` ~141 GB; 2nd M.2 slot currently empty). BIOS: Silent Mode (35W TDP), `SVM` & `IOMMU` enabled, Wake-on-LAN enabled (`Wake-on: g`, MAC `C8:FF:BF:04:75:3D`), `Auto Power On` / `Ac Loss Control` set to `Always Off` (manual power or WoL), backed by UPS.
- **Router:** ASUS RT-BE50 (`192.168.50.1`, stock ASUSWRT `3.0.0.6`, WAN behind ISP CGNAT — no inbound port forwarding). DHCP pool `.51–.254`; LAN DHCP DNS set to `1.1.1.1` / `1.0.0.1` (`advertise_router=0` to bypass `stop-dns-rebind`).
- **On-Demand GPU Workstation:** Mini-ITX PC (Ryzen 7 5700X, 64 GB DDR4, **RX 9070 XT 16 GB**, 1 TB NVMe, Windows) running `llama.cpp` + Vulkan for local LLMs. Keep heavy local LLM inference on this PC (can be woken via WoL), not on the K8 Plus.
- **Client Devices:** MacBook Pro M3 Pro (personal, primary client), MacBook Pro M2 (office — **keep company code/secrets strictly separate from personal home lab**), PS5 (manual IP `.3`), Nintendo Switch OLED (CFW), Smart TV.

## 2. Network, Proxmox & SSH Map (`192.168.50.0/24`)

All homelab SSH hosts use `~/.ssh/homelab` on macOS.

| IP | Proxmox ID | Name / SSH | Type | Spec | Role |
|---|---|---|---|---|---|
| `192.168.50.1` | — | `ssh router` | Router | Stock ASUSWRT | Gateway, Wi-Fi 7, DHCP, WoL (`ether-wake -i br0 <MAC>`) |
| `192.168.50.2` | Host | `ssh pve` | Bare-metal | Proxmox VE 9.3.1 | Hypervisor (`pve.nabhan.my.id`, `consoleblank=60`) |
| `192.168.50.3` | — | — | Console | Manual IP | PS5 (do not reassign) |
| `192.168.50.4` | CT `104` | `ssh pve 'pct enter 104'` | LXC (Debian 13) | 1 vCPU, 512 MB, 4G | `vpn-tailscale` — Tailscale Subnet Router (`192.168.50.0/24`, `onboot=1, order=1`) |
| `192.168.50.5` | CT `105` | `ssh pve 'pct enter 105'` | LXC (Debian 13) | 2 vCPU, 512 MB, 4G | `proxy-caddy` — Caddy + `caddy-dns/cloudflare` (`onboot=1, order=1`) |
| `192.168.50.6` | VM `106` | `ssh dev` / `ssh devapps` | VM (Ubuntu 26.04) | 8 vCPU, 12 GB, 100G thin | `devapps` — Coding workspace (`tmux`, Docker, Git, `~/work`, `onboot=1, order=2`) |
| `192.168.50.7` | VM `107` | `ssh apps` | VM (Ubuntu 26.04) | 4 vCPU, 8 GB, 60G thin | `apps` — Always-on 24/7 Docker stacks (`~/stacks`, `onboot=1, order=2`) |
| — | VM `9000` | — | Template | Ubuntu 26.04 LTS | `ubuntu-2604-tpl` — Cloud-Init template (user `nabhan`, SSH key, `discard=on`) |

Free static IP blocks for future expansion: `.8–.9` and `.16–.50` (note `.10–.15` are existing router reservations).

## 3. Placement & Architecture Decision Rules

When deciding where a new workload belongs:

1. **Always-on single-purpose infra (no Docker needed)** → **LXC** (Debian 13, ID `100 + last_octet`). Note: if cloned from `images.linuxcontainers.org` Debian 13 template, set static IP in `/etc/systemd/network/eth0.network` because `systemd-networkd` overrides `/etc/network/interfaces`.
2. **Active coding, side-projects, dev databases (Postgres/Mongo/Redis for dev), experiments** → **VM `106` (`devapps`, `.6`)** under `~/work/projects/`. Keep OS clean; run project runtimes/DBs in Docker Compose.
3. **Always-on self-hosted services (24/7)** → **VM `107` (`apps`, `.7`)** under `~/stacks/<app>/compose.yml` (one folder per app; each app brings its own DB container inside its compose network; bind-mount persistent data to `./data`).
4. **Heavy learning labs or high-risk experiments (Grafana+Prometheus+Loki dedicated, Splunk, ELK, K3s, Podman)** → **Clone a new Sandbox VM from `VM 9000`** (`ubuntu-2604-tpl`) so it can be snapshotted, stopped, or deleted cleanly.
5. **Heavy local LLM inference** → **Windows Mini-ITX PC (`RX 9070 XT 16 GB`)** with `llama.cpp` + Vulkan. Host only lightweight UI frontends (like Open WebUI) on `apps`.
6. **Storage constraint:** Only 256 GB NVMe is installed (~141 GB `local-lvm`). Avoid high-volume media/photo apps (Immich, Jellyfin) until a 2nd NVMe drive is added.

## 4. Domain, TLS & Exposure Conventions (`nabhan.my.id`)

- **Default: 100% Private (LAN + Tailscale)**
  - Add Cloudflare DNS record: `Type A`, Name `<sub >`, Content `192.168.50.5`, **Proxy OFF (DNS Only)**.
  - Add `/Users/nabhan/Work/homelab/caddy/sites/<sub>.caddy`:
    ```caddyfile
    <sub>.nabhan.my.id {
    	import cf_tls
    	reverse_proxy 192.168.50.7:<port>
    }
    ```
  - Caddy (`CT 105`) uses `CF_API_TOKEN` stored in `/etc/systemd/system/caddy.service.d/override.conf` (chmod `600`) for automatic Let's Encrypt DNS-01 certificates.
  - Note: Running bare `caddy validate` in a root shell fails because `CF_API_TOKEN` is only injected by systemd; use `CF_API_TOKEN=dummy caddy validate --config /etc/caddy/Caddyfile` or `systemctl reload caddy`.
- **Public Exposure (Only when explicitly requested):** Use **Cloudflare Tunnel (`cloudflared`)** targeted at a single specific service/port (works behind CGNAT), protected with **Cloudflare Access** for private tools. Never open router ports.

## 5. Standard Workflows

### Deploy Caddy Per-Site Configs
```bash
cd /Users/nabhan/Work/homelab
./deploy.sh caddy
```
Verify: `ssh pve 'pct exec 105 -- systemctl is-active caddy'` and `curl -sI https://<sub>.nabhan.my.id`.

### Deploy a Stack to `apps` (`.7`)
```bash
cd /Users/nabhan/Work/homelab
./deploy.sh apps <stack-name>   # or: ./deploy.sh apps all
```
Verify: `ssh apps 'docker ps'` and check container logs `ssh apps 'docker logs --tail 30 <container>'`.

### Graceful Shutdown & Wake-on-LAN
- Shutdown all VMs/CTs & host cleanly: `ssh pve 'systemctl poweroff'`
- Wake from LAN via ASUS router: `ssh router '/usr/sbin/ether-wake -i br0 C8:FF:BF:04:75:3D'`
- Enter BIOS remotely: `ssh pve 'systemctl reboot --firmware-setup'`

## 6. Guardrails

- Never commit `.env`, API tokens, SSH private keys, or `stacks/**/data/` to Git.
- Never store employer/office source code or credentials on personal home lab VMs.
- Never proxy consumer AI subscriptions (Gemini Pro / ChatGPT Plus) through unauthorized OAuth proxies; use official API keys or local `llama.cpp` for agent hubs.
- Do not install Docker directly on the Proxmox VE bare-metal host (`pve`).
