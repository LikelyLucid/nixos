# CLI proxy clients on non-NixOS hosts

The NixOS hosts get the proxy connection from SOPS through
[the declarative agent proxy service](../../docs/agent-proxy.md). Native Windows
and non-NixOS Linux hosts use the same reconciler and the same key file
convention, but a private key file replaces the SOPS secret.

Nothing here launches an agent, injects environment variables, or writes the key
into a client config. Each host keeps its own Codex/OpenCode installation; the
reconciler only owns the `cliproxy` connection, the default model, and the model
metadata that the endpoint advertises.

## Install

Linux (systemd user session):

```bash
git clone https://github.com/LikelyLucid/nixos ~/nixos
CLIPROXY_API_KEY=sk-... ~/nixos/contrib/agent-proxy/install-linux.sh
```

Windows (native, PowerShell 5.1 or later):

```powershell
$env:CLIPROXY_API_KEY = 'sk-...'
powershell -NoProfile -ExecutionPolicy Bypass -File .\contrib\agent-proxy\install-windows.ps1
# If %USERPROFILE%\nixos already exists for something else:
#   ... -Checkout "$HOME\nixos-config"
```

Both installers:

1. Clone or fast-forward this repository (the reconciler is the source of truth).
2. Create a private Python environment with `json5` and `tomlkit`. Debian and
   Ubuntu often ship `python3-venv` without `ensurepip`, so the Linux installer
   falls back to `pip install --user --break-system-packages`.
3. Write the key to `~/.config/cliproxy/client-api-key` and the base URL to
   `~/.config/cliproxy/base-url`, owner-only (`0600`, or a stripped ACL that
   keeps full control with the user on Windows).
4. Run `scripts/agent_proxy_config.py` once.
5. Install the timer/scheduled task that repeats the run every 15 minutes.
   On Windows the task repeats from the install time and also runs at logon.
   On Windows the task starts `run-hidden.vbs` through `wscript.exe`, so the
   periodic run never opens a console window; each run logs to
   `~/.local/share/agent-proxy/last-run.log`.

The spec passes `codex_version: "auto"`, so the native catalog URL follows an
upgraded Codex automatically. The proxy serves a Codex-native catalog only to
recent Codex releases; 0.172.0 is known good, and an older client keeps working
through fallback metadata but warns that the model is unknown.

`AGENT_PROXY_SYNC=0` (Linux) or `-NoSync` (Windows) stops the periodic
`git pull`. The reconciler itself never needs the network beyond the model
catalog fetch, so an offline run keeps the last valid catalog for the same
endpoint URL.

## Client fields

- **Codex** reads the pinned key with `cat` on Linux and
  `cmd /c type` on Windows through the native `auth.command` + `args` form.
  `model_catalog_url` is regenerated from the installed Codex version, so an
  upgraded Codex asks the endpoint for its own catalog shape.
- **OpenCode v2** uses `{file:<pinned key>}` in `providers.cliproxy.settings`.
  The installer and reconciler keep whichever filename the host already has
  (`opencode.jsonc` or `opencode.json`). The NixOS hosts restrict providers to
  the proxy; portable hosts pass `restrict_providers: false` so an existing
  Ollama or other provider keeps working.
- Pi and Claude Code are written only when `clients` names them. The Windows
  installer defaults to `codex,opencode`.

## Rotating the key

Replace `~/.config/cliproxy/client-api-key` on each host, then run the service
once (`systemctl --user start agent-proxy-config.service`, or the scheduled task).
The reconciler writes the new key to a per-endpoint runtime file and forces
OpenCode to reload its config, so the old key is never handed to a new endpoint.

## Uninstall

```bash
systemctl --user disable --now agent-proxy-config.timer
rm -f ~/.config/systemd/user/agent-proxy-config.{service,timer}
```

```powershell
Unregister-ScheduledTask -TaskName AgentProxyConfig -Confirm:$false
```

Client configs keep the `cliproxy` provider entry until you remove it; delete
that block and the default-model line to return a client to its own account.
