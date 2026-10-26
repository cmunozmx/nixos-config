# nixos-config

Personal configuration for the `deanvlue` machines: NixOS hosts and a
Home Manager-only host, with shared modules and dotfiles.

## Layout

```text
hosts/
  dragonfly/                  NixOS (flake)
    system/                   flake.nix, configuration.nix, hardware*.nix
    deanvlue/                 home.nix, gitconfig, .tmux.conf, .wezterm.lua
  blaxos/                     NixOS ThinkPad T495 (flake)
    configuration.nix         system config
    hardware.nix, hardware-configuration.nix
    deanvlue/home.nix         Home Manager config
  minicat/                    Home Manager only, on Bluefin (flake)
    flake.nix, home.nix
    stow/                     dotfiles, one stow package per tool
    flatpak/overrides/        flatpak permission keyfiles (Flatseal)
    inventory/                exported app lists (brew.txt, flatpaks.txt)
    scripts/                  stow-apply.sh, flatpak-overrides.sh, audit.sh
modules/
  common.nix                  NixOS settings shared by the NixOS hosts
  packages.nix                Home Manager packages (used by minicat)
```

| Host       | Type                      | System config                         | Home Manager                         |
| ---------- | ------------------------- | ------------------------------------- | ------------------------------------ |
| `dragonfly`| NixOS                     | `hosts/dragonfly/system`              | `hosts/dragonfly/deanvlue/home.nix`  |
| `blaxos`   | NixOS (ThinkPad T495)     | `hosts/blaxos`                        | `hosts/blaxos/deanvlue/home.nix`     |
| `minicat`  | Home Manager on Bluefin   | none                                  | `hosts/minicat/home.nix`             |

## Shared modules

`modules/common.nix` is imported by the NixOS hosts (`dragonfly`, `blaxos`).
Host `configuration.nix` files add their own hardware and package differences.
`modules/packages.nix` is imported by `hosts/minicat/home.nix`.

## dragonfly

NixOS on `x86_64-linux`. Apply from the repository root:

```sh
sudo nixos-rebuild switch --flake hosts/dragonfly/system#dragonfly
```

Home Manager config is in `hosts/dragonfly/deanvlue/home.nix`. It is not exposed
as a flake output, so apply it directly:

```sh
home-manager switch -f hosts/dragonfly/deanvlue/home.nix
```

Its files (`gitconfig`, `.tmux.conf`, `.wezterm.lua`) live in
`hosts/dragonfly/deanvlue/`.

## blaxos

NixOS on `x86_64-linux`, using a flake that also exposes a standalone Home Manager
configuration:

```sh
sudo nixos-rebuild switch --flake hosts/blaxos#blaxos
home-manager switch --flake hosts/blaxos#deanvlue
```

## minicat

Home Manager only, on Bluefin. Dotfiles are symlinked by GNU stow, not by
Home Manager, so the Home Manager config only manages packages.

```sh
home-manager switch --flake hosts/minicat#deanvlue
```

Bootstrap, run from the repository root:

1. Install Nix with flakes (Determinate installer supports ostree/Bluefin).
2. Apply the Home Manager config with the command above.
3. Link dotfiles: `hosts/minicat/scripts/stow-apply.sh` (dry run), then
   `hosts/minicat/scripts/stow-apply.sh --backup` to move existing real files
   aside, then `hosts/minicat/scripts/stow-apply.sh --apply`.
4. Re-apply flatpak permissions: `hosts/minicat/scripts/flatpak-overrides.sh`.
5. Run `hosts/minicat/scripts/audit.sh` before every push. It scans the whole
   repository for secrets.

## Formatting

Neovim formats Nix files with `nixfmt` on save. To format manually:

```sh
find hosts modules -name '*.nix' -exec nixfmt {} +
```

## Secrets

Secrets never live in this repository. Local ones go in `~/.config/secrets/`
(mode 600, untracked). The root `.gitignore` is an allowlist that also blocks
common secret file names such as `*secret*`, `id_*`, `*.pem` and `.env*`.
