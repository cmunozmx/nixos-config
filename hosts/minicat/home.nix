{ lib, ... }:

{
  home.username = "deanvlue";
  # NixOS default; the standalone Bluefin output in flake.nix overrides to /var/home.
  home.homeDirectory = lib.mkDefault "/home/deanvlue";
  home.stateVersion = "25.05";

  imports = [ ../../modules/packages.nix ];

  # Dotfiles are symlinked by GNU stow (see ./stow, ./scripts/stow-apply.sh).
  # Do NOT enable programs.zsh/git/tmux/starship/atuin config here: home-manager
  # would generate the same files and collide with stow. Packages only.
  programs.home-manager.enable = true;

  services.syncthing.enable = true; # keys copied out-of-band, never via git
}
