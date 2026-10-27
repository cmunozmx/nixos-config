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

### Layout

| Path                        | Purpose                                                        |
|-----------------------------|----------------------------------------------------------------|
| `hosts/minicat/flake.nix`   | Flake with one output, `homeConfigurations.deanvlue`           |
| `hosts/minicat/home.nix`    | Home Manager entry point; imports `modules/packages.nix`       |
| `modules/packages.nix`      | Packages (migrated from `inventory/brew.txt`)                  |
| `hosts/minicat/stow/`       | One stow package per tool; mirrors `$HOME` layout              |
| `hosts/minicat/flatpak/`    | Flatpak permission overrides (Flatseal keyfiles)               |
| `hosts/minicat/inventory/`  | Reference lists of brew formulae and flatpak apps              |
| `hosts/minicat/scripts/`    | `stow-apply.sh`, `flatpak-overrides.sh`, `audit.sh`            |

Ownership is split on purpose. Nix owns packages. Stow owns dotfiles. Flatpak
owns sandboxed GUI apps and their permissions.

### Prerequisites

- Bluefin (Fedora ostree image), logged in as `deanvlue`.
- A writable `/nix`. Bluefin's root filesystem is read-only (composefs), and
  `/nix` does not exist on this machine (checked). The Determinate installer's
  ostree planner works around this by storing the store in `/var/home/nix` and
  bind-mounting it on `/nix`. **This does not work on this machine yet.**
  - The `nix-directory.service` and `nix.mount` units that did exist were
    removed. `systemctl start nix-directory.service` now reports "Unit not
    found".
  - The earlier run of that unit (18:12, Oct 26) failed in its `chattr -i /`
    step with "Operation not supported while reading flags on /". The root is
    a composefs overlay, which doesn't support `chattr`, so the unit cannot
    create `/nix` here.
  - `/nix` and `/var/home/nix` do not exist.
  - Community reports show the same failure on Bluefin LTS
    ([Bluefin LTS testing thread](https://universal-blue.discourse.group/t/call-for-testing-bluefin-lts-alpha/5841.md?page=3)).
  Until a writable `/nix` exists, the Nix steps below cannot run.
- Nix with flakes enabled. Use the Determinate installer, which has an ostree
  planner ([Determinate installer README](https://github.com/DeterminateSystems/nix-installer)):
  `curl -fsSL https://install.determinate.systems/nix | sh -s -- install`
- `stow` on the PATH. It is not on the PATH in the current shell, so install
  it first (for example with `brew install stow`, or add it to
  `modules/packages.nix`), then confirm with `stow --version`.
- Flathub configured: `flatpak remote-list` should show `flathub`.

### First-time setup

Run everything from the repository root unless a step says otherwise.

1. **Check the flake evaluates before switching.**
   `nix flake check hosts/minicat`
   The first run creates `hosts/minicat/flake.lock`. Commit that file so the
   nixpkgs revision is pinned and the next machine gets the same packages.
2. **Build without activating.** This catches missing or misspelled attributes
   in `modules/packages.nix` before anything is linked into your profile.
   `nix build .#homeConfigurations.deanvlue.activationPackage --dry-run -L`
   Note: `packages.nix` says its attribute names are unverified. Run
   `nix search nixpkgs <name>` for any package that fails here, and fix the
   name in `packages.nix`.
3. **Activate Home Manager.**
   `home-manager switch --flake hosts/minicat#deanvlue`
   If `home-manager` is not on the PATH yet, bootstrap it once with
   `nix run home-manager/master -- switch --flake hosts/minicat#deanvlue`.
   Then open a new shell and run `which home-manager`.
4. **Link dotfiles with stow.** Stow refuses to overwrite real files, so do
   these in order:
   1. `hosts/minicat/scripts/stow-apply.sh`
      Dry run. Read the output. Each `LINK:` line is a symlink it would create.
      Any `WARNING` or `existing target` line names a real file that blocks
      the link.
   2. `hosts/minicat/scripts/stow-apply.sh --backup`
      Moves each conflicting real file to `<name>.pre-stow`. Files that are
      already symlinks are left alone.
   3. `hosts/minicat/scripts/stow-apply.sh --apply`
      Creates the links.
   4. Verify: `ls -l ~/.zshrc ~/.gitconfig ~/.tmux.conf`. Each should point
      into `hosts/minicat/stow/`.
   5. Once the new config works, delete the `*.pre-stow` backups you no longer
      need. They can hold old secrets or tokens, so check them first.
5. **Restore flatpak permissions.** `hosts/minicat/scripts/flatpak-overrides.sh`
   copies each file in `flatpak/overrides/` to
   `~/.local/share/flatpak/overrides/`. It does not install apps. See
   "Flatpak apps" below for that.
6. **Open a new terminal** and confirm the shell loads cleanly and the
   packages from `packages.nix` are on the PATH.

### Flatpak apps

`inventory/flatpaks.txt` is tab-separated: app ID, remote, and installation
(`user` or `system`). There is no install script yet. Install from the list
with:

```sh
while IFS=$'\t' read -r app remote scope; do
  flatpak install --"$scope" -y "$remote" "$app"
done < hosts/minicat/inventory/flatpaks.txt
```

Then run step 5 above to restore permissions. Note that `flatpak install`
fails on an app that is already installed. Re-running the loop is safe only
if you ignore those errors.

### Homebrew formulae

`inventory/brew.txt` lists the formulae from the old machine. Most are now
in `modules/packages.nix`. Anything not yet in Nix is only a reference. Check
`packages.nix` before installing a formula with `brew install`, so the
same tool is not installed twice.

### Adding or changing things

- **Package:** edit `modules/packages.nix`, then run step 2 and step 3 again.
- **Dotfile:** edit the file under `hosts/minicat/stow/<package>/`. Symlinks
  mean the change is live immediately. No re-stow is needed. A new file needs
  a re-run of `stow-apply.sh --apply`.
- **Flatpak permission:** change it in Flatseal, then re-export the keyfile
  into `flatpak/overrides/<app-id>` and commit it.
- **Do not** enable `programs.zsh`, `programs.git`, `programs.tmux`,
  `programs.starship`, or `programs.atuin` in Home Manager. Each one writes
  a file that stow also manages, and the two would fight over it.

### Before every push

Run `hosts/minicat/scripts/audit.sh`. It scans every tracked and untracked
file, not just the minicat host, for private keys, API tokens, and
password-style assignments. It also flags files named like history, keys,
password databases, `hosts.yml`, `auth.json`, and `.env`. It exits non-zero
on any match, so a failed run blocks the push. Fix or remove the match before
committing.

### Rolling back

- **Packages:** `home-manager generations` lists past generations. Activate
  one with its `activate` path.
- **Dotfiles:** remove the links with `stow -D -t "$HOME" */` from
  `hosts/minicat/stow`, then move `*.pre-stow` files back.
- **Flatpak overrides:** delete the file in `~/.local/share/flatpak/overrides/`
  for the app you want to reset.

## Formatting

Neovim formats Nix files with `nixfmt` on save. To format manually:

```sh
find hosts modules -name '*.nix' -exec nixfmt {} +
```

## Secrets

Secrets never live in this repository. Local ones go in `~/.config/secrets/`
(mode 600, untracked). The root `.gitignore` is an allowlist that also blocks
common secret file names such as `*secret*`, `id_*`, `*.pem` and `.env*`.
