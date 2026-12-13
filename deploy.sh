#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat << 'EOF'
Usage:
  ./deploy.sh caddy                  Sync Caddyfile & sites/*.caddy to CT 105 and reload Caddy
  ./deploy.sh apps <stack|all>       Sync stacks/ to VM apps (preserving data/) and run compose up -d

Examples:
  ./deploy.sh caddy
  ./deploy.sh apps homepage
  ./deploy.sh apps all
EOF
}

deploy_caddy() {
  echo "==> Deploying Caddy per-site configs to CT 105 (proxy-caddy)..."
  ssh pve 'pct exec 105 -- mkdir -p /etc/caddy/sites && pct exec 105 -- rm -f /etc/caddy/sites/*.caddy'
  COPYFILE_DISABLE=1 tar -C "$REPO_DIR/caddy" -cf - Caddyfile sites \
    | ssh pve 'pct exec 105 -- tar -C /etc/caddy -xf -'
  ssh pve 'pct exec 105 -- chown -R root:root /etc/caddy/Caddyfile /etc/caddy/sites && pct exec 105 -- systemctl reload caddy && pct exec 105 -- systemctl is-active caddy'
  echo "==> Caddy reloaded successfully!"
}

deploy_apps() {
  local target="${1:-}"
  if [[ -z "$target" ]]; then
    usage
    exit 1
  fi

  echo "==> Syncing stacks/ to VM apps (192.168.50.7), preserving runtime data/..."
  rsync -az \
    --exclude 'data/' \
    --exclude 'beszel_data/' \
    --exclude '.env' \
    --exclude '.DS_Store' \
    "$REPO_DIR/stacks/" apps:~/stacks/

  if [[ "$target" == "all" ]]; then
    for dir in "$REPO_DIR"/stacks/*/; do
      [[ -f "${dir}compose.yml" ]] || continue
      local name
      name="$(basename "$dir")"
      echo "==> Starting stack: $name"
      ssh apps "mkdir -p ~/stacks/$name/data && docker compose -f ~/stacks/$name/compose.yml up -d"
    done
  else
    if [[ ! -f "$REPO_DIR/stacks/$target/compose.yml" ]]; then
      echo "Error: stack '$target' not found at stacks/$target/compose.yml" >&2
      exit 1
    fi
    echo "==> Starting stack: $target"
    ssh apps "mkdir -p ~/stacks/$target/data && docker compose -f ~/stacks/$target/compose.yml up -d"
  fi

  echo "==> Running containers on apps:"
  ssh apps 'docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
}

case "${1:-}" in
  caddy)
    deploy_caddy
    ;;
  apps)
    deploy_apps "${2:-}"
    ;;
  *)
    usage
    exit 1
    ;;
esac
