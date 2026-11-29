#!/usr/bin/env bash
# Install the CLI proxy reconciliation used by the NixOS hosts on a non-NixOS Linux host.
#
# The host keeps its own Codex/OpenCode installations. This script only provides the
# reconciler, a private copy of the proxy key, and a user timer that keeps native
# client configuration and model metadata in sync with the endpoint.
set -euo pipefail

repo=${AGENT_PROXY_REPO:-https://github.com/LikelyLucid/nixos}
checkout=${AGENT_PROXY_CHECKOUT:-$HOME/nixos}
base_url=${CLIPROXY_BASE_URL:-https://cliproxy.likelylucid.com/v1}
key_file=${CLIPROXY_KEY_FILE:-$HOME/.config/cliproxy/client-api-key}
url_file=${CLIPROXY_URL_FILE:-$HOME/.config/cliproxy/base-url}
clients=${AGENT_PROXY_CLIENTS:-codex,opencode}
sync_repo=${AGENT_PROXY_SYNC:-1}
state=$HOME/.local/share/agent-proxy
venv=$state/venv
spec=$state/spec.json
unit_dir=$HOME/.config/systemd/user

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null || die "git is required"
command -v python3 >/dev/null || die "python3 is required"
command -v systemctl >/dev/null || die "systemd user manager is required"
command -v codex >/dev/null || die "codex was not found on PATH; install it or pass a PATH that contains it"

# 1. Checkout the repository that owns the reconciler and the model mapping.
if [ -d "$checkout/.git" ]; then
  git -C "$checkout" fetch --quiet origin main
  git -C "$checkout" merge --ff-only --quiet origin/main || say "note: $checkout has local changes; using the checked-out revision"
else
  say "cloning $repo into $checkout"
  git clone --quiet "$repo" "$checkout"
fi
script=$checkout/scripts/agent_proxy_config.py
[ -f "$script" ] || die "reconciler missing at $script"

# 2. Private Python environment for the reconciler (json5 and tomlkit).
#    Debian/Ubuntu often ship `venv` without ensurepip; fall back to a user install.
python_cmd=
if [ -x "$venv/bin/pip" ]; then
  python_cmd=$venv/bin/python
  "$venv/bin/pip" install --quiet --upgrade json5 tomlkit
elif python3 -m venv "$venv" >/dev/null 2>&1 && [ -x "$venv/bin/pip" ]; then
  say "creating $venv"
  python_cmd=$venv/bin/python
  "$venv/bin/pip" install --quiet --upgrade pip
  "$venv/bin/pip" install --quiet json5 tomlkit
else
  rm -rf "$venv"
  say "no usable venv; installing json5 and tomlkit into the user site-packages"
  python3 -m pip install --quiet --user --break-system-packages json5 tomlkit 2>/dev/null \
    || python3 -m pip install --quiet --user json5 tomlkit
  python_cmd=$(command -v python3)
fi
"$python_cmd" -c 'import json5, tomlkit' || die "the reconciler dependencies did not install"

# 3. Private connection values. The key is supplied once; rotations replace it here.
mkdir -p "$(dirname "$key_file")" "$(dirname "$url_file")" "$state"
chmod 700 "$(dirname "$key_file")" "$state"
if [ ! -s "$key_file" ]; then
  if [ -n "${CLIPROXY_API_KEY:-}" ]; then
    printf '%s\n' "$CLIPROXY_API_KEY" > "$key_file"
  else
    read -r -s -p "CLI proxy API key (sk-...): " key_input
    printf '\n' >&2
    printf '%s\n' "$key_input" > "$key_file"
  fi
fi
chmod 600 "$key_file"
printf '%s\n' "$base_url" > "$url_file"
chmod 600 "$url_file"

# 4. Spec: everything the reconciler may touch, and nothing it may not.
#    "auto" resolves the installed Codex version on every run.
codex_version=auto
python3 - "$spec" "$HOME" "$key_file" "$url_file" "$codex_version" "$clients" <<'PY'
import json, sys
path, home, key, url, version, clients = sys.argv[1:]
document = {
    "home": home,
    "key_file": key,
    "url_file": url,
    "cat_executable": "/usr/bin/cat",
    "codex_version": version,
    "clients": [c for c in clients.split(",") if c],
    "restrict_providers": False,
}
with open(path, "w", encoding="utf-8") as stream:
    json.dump(document, stream, indent=2)
    stream.write("\n")
PY
chmod 600 "$spec"

# 5. User units. The timer refreshes model metadata; it never blocks a client start.
mkdir -p "$unit_dir"
if [ "$sync_repo" = "1" ]; then
  pull="git -C $(printf '%q' "$checkout") pull --ff-only --quiet || true"
  note="This run fast-forwards $checkout from $repo first."
else
  pull=":"
  note="Repository sync is disabled (AGENT_PROXY_SYNC=0)."
fi
cat > "$state/run.sh" <<RUN
#!/bin/sh
set -u
$pull
exec $(printf '%q' "$python_cmd") $(printf '%q' "$script") --spec $(printf '%q' "$spec")
RUN
chmod 700 "$state/run.sh"

cat > "$unit_dir/agent-proxy-config.service" <<UNIT
[Unit]
Description=Reconcile native AI agent configuration from the CLI proxy endpoint
After=network-online.target

[Service]
Type=oneshot
WorkingDirectory=$HOME
Environment=HOME=$HOME
ExecStart=$state/run.sh
TimeoutStartSec=5min
UMask=0077
UNIT
cat > "$unit_dir/agent-proxy-config.timer" <<'UNIT'
[Unit]
Description=Refresh CLI proxy model metadata independently of app startup

[Timer]
OnBootSec=1min
OnUnitInactiveSec=15min
RandomizedDelaySec=30s
Persistent=true

[Install]
WantedBy=timers.target
UNIT

systemctl --user daemon-reload
systemctl --user enable --now agent-proxy-config.timer
systemctl --user start agent-proxy-config.service || true

say "installed agent-proxy-config.timer; $note"
say "logs: journalctl --user -u agent-proxy-config.service -n 30"
say "verify: codex --version && codex exec 'reply with the model name'"
