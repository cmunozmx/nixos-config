# Home Manager packages for minicat, migrated from hosts/minicat/inventory/brew.txt.
# Attribute names are unverified until `nix search nixpkgs <name>` has been run.
{ pkgs, lib, ... }:

let
  # Names that move around in nixpkgs; skipped silently if missing.
  avail = names: map (n: pkgs.${n}) (lib.filter (n: pkgs ? ${n}) names);
in
{
  home.packages = with pkgs; [
    # AI / LLM tooling
    aichat
    mods

    # Containers and cloud
    podman-compose
    podman-tui
    flyctl
    helm
    k3sup
    k9s
    kubectx
    step-cli
    cosign

    # Languages and runtimes
    bun
    go
    luarocks
    micromamba
    mise
    pyenv

    # Git and forges
    gh
    glab
    git-filter-repo
    chezmoi

    # Shell and terminal
    atuin
    bat
    bottom
    btop
    direnv
    eza
    fd
    glow
    most
    nom
    pass
    ripgrep
    shellcheck
    starship
    tealdeer
    television
    tmux
    trash-cli
    ugrep
    w3m
    zoxide
    zsh-autosuggestions

    # Editors and build tools
    act
    cmake
    cmatrix
    graphviz
    neovim
    pandoc
    asciidoc

    # Documents and media
    mpd
    mpv
    ocrmypdf
    poppler-utils
    sdl2-compat
    whisper-cpp

    # Networking, security, misc
    freerdp
    ipmitool
    kanata
    libarchive
    libpq
    nmap
    stress-ng
    syncthing
    wimlib
    yq-go
    yubikey-agent

    # Added from the NixOS migration inventory (brew + pipx)
    aria2
    ansible
    chafa
    delta
    dysk
    foot
    mpc
    python3Packages.impacket
    qmk
    stow
    uv
  ] ++ avail [
    "goose-cli" "gemini-cli" "opencode" "llm" "ramalama" "claude-code"
  ];
}

# Not mapped (no nixpkgs equivalent found, or handled elsewhere):
#   block-goose-cli, gplugin, herdr  - check nixpkgs or keep as brew/manual
#   gemini-cli, ramalama             - listed as nixpkgs candidates, verify
#   opencode, qwen-code, llm, nvm    - unsure of nixpkgs attr; nvm also sourced from brew path in zshrc
#   dysk, uutils-coreutils           - uutils conflicts with coreutils; skipped
#   bash-preexec                     - source it from a stow zsh config instead
