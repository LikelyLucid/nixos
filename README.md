# LikelyLucid NixOS configuration

This flake provides these systems:

- `artsxps` — the main NixOS desktop
- `nixos-wsl` — the WSL development environment
- `generic` — a hardware-neutral base for new NixOS installations
- `agent-server` — a headless physical server for coding agents, T3 Code and Tailscale SSH
- `artslaptop` — the agent server configuration with laptop hardware and Wi-Fi

See [Coding agent server](docs/agent-server.md) for hardware preparation,
tailnet enrollment, private proxy credentials and model discovery.

## Where to edit

| Change | Source |
| --- | --- |
| Install packages | [All hosts](modules/home.nix) · [Desktop](modules/home/desktop.nix) · [Desktop utilities](modules/desktop/utilities.nix) |
| Change shell aliases or the rebuild path | [Zsh](modules/dev/zsh.nix) · [`programs.nh.flake`](modules/system/base.nix) |
| Adjust windows, animations or shortcuts | [Hyprland Lua](modules/window-manager/hyprland.lua) · [Super + / cheatsheet](modules/window-manager/hyprland-config.nix) · [Hex shortcuts](modules/audio/hex.nix) |
| Add a Super + X menu item | [Rofi labels and actions](modules/window-manager/rofi-system.nix) |
| Set default apps | [Folders, text and archives](modules/desktop/file-associations.nix) · [Media](modules/media/viewers.nix) · [Browser](modules/browsers/helium.nix) · [Office and PDF](modules/office/craft-office.nix) |
| Change fonts, cursor or terminal | [Desktop theme](modules/appearance/desktop-theme.nix) · [Ghostty](modules/desktop/ghostty.nix) |
| Adjust wallpaper, locking or sleep | [Wallpaper and lock screen](modules/window-manager/wallpaper.nix) · [Living ASCII](modules/window-manager/living-ascii.nix) · [Idle timers](modules/window-manager/idle.nix) |
| Configure devices and sync | [Bluetooth](modules/hardware/bluetooth.nix) · [KDE Connect](modules/networking/kde-connect.nix) · [Syncthing](modules/networking/syncthing.nix) |
| Change a single machine | [Host configurations](modules/hosts) |

Run `scripts/check-dendritic.py .` for quick syntax and module checks.
For a new file, run `git add -N path/to/file` so Git-backed flake evaluations
can see it. Follow [Validation](#validation) before applying a change.

## Architecture

The flake follows the [dendritic pattern](https://github.com/mightyiam/dendritic).
Every Nix file under `modules/` is a top-level flake-parts module. Feature files
contribute deferred NixOS or Home Manager modules, and host files compose those
modules into complete systems. `dendritic-policy.json` is the strict allowlist
for module groups, hosts, and approved repository-local option modules.

```text
flake.nix                       # Inputs and the flake-parts/import-tree entry point
modules/
├── module-options.nix          # nixos.modules, homeManager.modules, configurations
├── home-manager.nix            # Nested Home Manager integration
├── home.nix                    # Shared lucid Home Manager configuration
├── home/
│   ├── desktop.nix             # Desktop package list
│   ├── agent-server.nix        # Agent server home configuration
│   └── wsl.nix                 # WSL-only Home Manager configuration
├── overlays.nix                # Shared package overlays
├── sops.nix                    # sops-nix integration
├── hosts/
│   ├── agent-server/           # Shared server settings and server hardware
│   ├── artslaptop/             # Laptop hardware and host composition
│   ├── artsxps/
│   │   ├── configuration.nix   # artsxps module and host composition
│   │   └── hardware.nix        # artsxps hardware contribution
│   ├── generic/
│   │   ├── configuration.nix          # hardware-neutral base host
│   │   └── hardware-configuration.nix # replaceable hardware placeholder
│   └── wsl/
│       └── configuration.nix   # WSL module and host composition
└── <feature>/                  # One feature per top-level module
```

`import-tree` recursively imports `modules/**/*.nix`. File paths describe
features; they do not determine whether a file is a NixOS or Home Manager
module.

### Module groups

| Group                         | Purpose                                   |
| ----------------------------- | ----------------------------------------- |
| `nixos.modules.common`        | All hosts                                 |
| `nixos.modules.desktop`       | Desktop NixOS features                    |
| `nixos.modules.agent-server`  | Agent server and artslaptop               |
| `nixos.modules.artslaptop`    | Laptop hardware and networking            |
| `nixos.modules.artsxps`       | Machine-specific hardware and settings    |
| `nixos.modules.generic`       | Hardware-neutral installation template    |
| `nixos.modules.wsl`           | WSL-specific settings                     |
| `homeManager.modules.common`  | Home configuration on all hosts           |
| `homeManager.modules.agent-server` | Agent server and artslaptop           |
| `homeManager.modules.desktop` | Desktop-only home configuration           |
| `homeManager.modules.wsl`     | WSL-only home configuration               |

Firefox, Pandoc and Plasma are optional groups. Import the group in the
relevant host configuration to enable it.

## Extending the configuration

Add a feature by creating a top-level module under `modules/` and merging into
the narrowest existing group.

```nix
# modules/tools/example.nix
{ ... }:
{
  homeManager.modules.common =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.example ];
    };
}
```

For desktop NixOS configuration:

```nix
{ ... }:
{
  nixos.modules.desktop = {
    services.example.enable = true;
  };
}
```

Use the top-level `inputs` argument when a feature needs a flake input. Close
over that input in the deferred module instead of adding `specialArgs` or
`extraSpecialArgs`.

```nix
{ inputs, ... }:
{
  homeManager.modules.desktop = {
    imports = [ inputs.example.homeModules.default ];
  };
}
```

Do not add import-only aggregator files. Deferred modules with the same group
name merge automatically.

## Security boundaries

This configuration does not provision scheduled backups.
Storage encryption and fingerprint-authentication boundaries are recorded in
[`docs/security.md`](docs/security.md).

## Notifications

Hokum owns `org.freedesktop.Notifications`. Press `Super + N`, choose
**Notifications** in the system menu, or open **Hokum** from the launcher.
See [Notifications](docs/notifications.md) for the service, the wallust theme,
Do not disturb and dismissing cards.

## Browser automation

Use Browse to drive a paired Chromium profile through MCP or the CLI. See
[Use Browse](docs/browse.md) for profile selection, tab ownership, and handoff.

Cua Spaces provides separate Linux desktops for agents through rootless Podman.
See [Cua Spaces](docs/cua-spaces.md) for the app, CLI, and first-run setup.

## Validation

The configured Git hooks automate validation:

- pre-commit materializes the staged Git tree in isolation and rejects Nix
  formatting drift, dendritic policy violations, Statix findings, and dead code
- pre-push repeats the architecture and static checks, then runs
  `nix flake check`

The commit hook never formats or stages files, so unstaged hunks cannot leak into
a commit. Install the hooks in a new clone with:

```bash
scripts/install-git-hooks.sh
```

Run `nix fmt` to format Nix files with the formatter pinned by the flake.
To check formatting without changing files, run the sandboxed repository check.
It also checks dendritic structure, Statix findings, and dead code:

```bash
nix build --no-link .#checks.x86_64-linux.repository
```

Nix can reuse the result when only files outside the check's inputs change.
The check reads Nix files, the dendritic policy and checker, and Statix settings.

Run `nix develop .#validation` for a shell with the pinned validation tools.
Run the full flake checks and build the host before applying changes:

```bash
nix flake check --no-warn-dirty
nix build --no-link .#nixosConfigurations.artsxps.config.system.build.toplevel
```

On `artsxps`, Nix starts garbage collection during builds if free store space
drops below 20 GiB. It tries to recover to 35 GiB and leaves profile generations
and other GC roots in place. The weekly cleanup still handles generation retention.

Apply the main system after committing and pushing:

```bash
sudo nixos-rebuild switch --flake /home/lucid/nixos#artsxps
```

Evaluate the WSL configuration with:

```bash
nix build .#nixosConfigurations.nixos-wsl.config.system.build.toplevel --dry-run
```

For a new hardware installation, generate hardware support with the installer
and replace the placeholder definitions in
`modules/hosts/generic/hardware-configuration.nix` before building:

```bash
nixos-generate-config --show-hardware-config
nix build .#nixosConfigurations.generic.config.system.build.toplevel --dry-run
```

## Repository workflow

1. Preserve unrelated working-tree changes.
2. Format and run `nix flake check`.
3. Build the affected host.
4. Commit and push the configuration.
5. Switch only after the commit is durable.

Changes to `~/dotfiles/` follow a separate commit/push/lock-update workflow
documented in `AGENTS.md`.
