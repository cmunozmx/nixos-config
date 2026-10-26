{ pkgs, ... }:

{
  home.username = "deanvlue";
  home.homeDirectory = "/var/home/deanvlue";
  home.stateVersion = "25.05";

  imports = [ ../../modules/packages.nix ];

  # Dotfiles are symlinked by GNU stow (see ../stow, ../scripts/stow-apply.sh).
  # Do NOT enable programs.zsh/git/tmux/starship/atuin config here: home-manager
  # would generate the same files and collide with stow. Packages only.
  programs.home-manager.enable = true;
}
