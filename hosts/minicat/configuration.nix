# minicat: NixOS system config, generated from the Bluefin-dx 45 inventory
# (rpm-ostree layered pkgs, flatpaks, GNOME extensions, locale/keyboard).
# hardware-configuration.nix must be generated on the machine:
#   sudo nixos-generate-config --show-hardware-config > hardware-configuration.nix
{ config, pkgs, lib, ... }:

let
  # Keep eval working if a package name is missing in the pinned nixpkgs.
  avail = set: names: map (n: set.${n}) (lib.filter (n: set ? ${n}) names);
in
{
  imports = [ ./hardware-configuration.nix ];

  # ---------- Boot / hardware (AMD Barcelo, UEFI) ----------
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.initrd.kernelModules = [ "amdgpu" ];
  boot.kernelPackages = pkgs.linuxPackages_latest;

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = true;
  hardware.graphics = { enable = true; enable32Bit = true; };
  hardware.bluetooth.enable = true;
  services.fwupd.enable = true;

  # ---------- Identity / locale ----------
  networking.hostName = "minicat";
  networking.networkmanager.enable = true;
  time.timeZone = "America/Mexico_City";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "la-latin1";
  services.xserver.xkb = { layout = "latam,us"; options = "grp:alt_shift_toggle"; };

  # ---------- Desktop: GNOME ----------
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.gnome.gnome-remote-desktop.enable = true;
  programs.dconf.enable = true;
  programs.kdeconnect = { enable = true; package = pkgs.gnomeExtensions.gsconnect; };

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true; # qjackctl, JackTrip, SuperCollider, Pd
  };

  # ---------- Nix ----------
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    trusted-users = [ "root" "deanvlue" ];
  };
  nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 14d"; };
  nixpkgs.config.allowUnfree = true;
  programs.nix-ld.enable = true; # prebuilt binaries in ~/.local/bin, mise, etc.

  # ---------- User ----------
  programs.zsh.enable = true;
  users.users.deanvlue = {
    isNormalUser = true;
    description = "deanvlue";
    shell = pkgs.zsh;
    extraGroups = [ "wheel" "networkmanager" "libvirtd" "podman" "dialout" "plugdev" "input" "video" "audio" ];
  };
  home-manager.users.deanvlue = import ./home.nix;

  # ---------- Services that were part of Bluefin(-dx) ----------
  services.earlyoom.enable = true;               # layered rpm: earlyoom
  services.locate = { enable = true; package = pkgs.plocate; }; # layered rpm: plocate
  services.tailscale.enable = true;
  services.pcscd.enable = true;                  # YubiKey
  services.udev.packages = with pkgs; [ yubikey-personalization qmk-udev-rules game-devices-udev-rules platformio-core.udev openrgb ];
  hardware.uinput.enable = true;                 # kanata
  services.printing.enable = true;
  services.avahi = { enable = true; nssmdns4 = true; };
  services.flatpak.enable = true;

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    dockerSocket.enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  virtualisation.spiceUSBRedirection.enable = true;

  programs.steam.enable = false; # Steam stays a flatpak (same app); flip if you prefer native

  # ---------- System packages (rpm-ostree layered + base tools) ----------
  environment.systemPackages = with pkgs; [
    git curl wget vim distrobox podman-compose podman-tui
    gnome-tweaks
    # dev toolchain (layered: clang cmake ninja-build gcc-c++)
    clang cmake ninja gcc gnumake pkg-config
    # dev libraries (layered *-devel). Prefer per-project devShells + direnv.
    alsa-lib atk cairo dbus gdk-pixbuf glib gtk3 gtk4 gtk4-layer-shell
    libadwaita libusb1 libxkbcommon pango systemd.dev wayland wayland-protocols openssl
    xorg.libX11 xorg.libxcb xorg.libXcursor xorg.libXi xorg.libXinerama xorg.libXrandr xorg.libXtst
    orca-slicer # replaces orcaslicer-origin flatpak
  ] ++ avail pkgs.gnomeExtensions [
    "iso-clock" "tailscale-qs" "quake-terminal" "appindicator"
    "blur-my-shell" "dash-to-dock" "logo-menu"
  ];

  # ---------- Flatpaks (nix-flatpak), deduped from `flatpak list` ----------
  # The 5 apps from the `fedora` remote are moved to flathub.
  services.flatpak.remotes = [{ name = "flathub"; location = "https://dl.flathub.org/repo/flathub.flatpakrepo"; }];
  services.flatpak.update.auto = { enable = true; onCalendar = "weekly"; };
  services.flatpak.packages = [
    # GNOME core (shipped as flatpaks on Bluefin)
    "org.gnome.Calculator" "org.gnome.Calendar" "org.gnome.Characters" "org.gnome.Connections"
    "org.gnome.Contacts" "org.gnome.DejaDup" "org.gnome.FileRoller" "org.gnome.Fractal"
    "org.gnome.Logs" "org.gnome.Loupe" "org.gnome.Maps" "org.gnome.NautilusPreviewer"
    "org.gnome.Papers" "org.gnome.Podcasts" "org.gnome.Snapshot" "org.gnome.TextEditor"
    "org.gnome.Weather" "org.gnome.World.PikaBackup" "org.gnome.baobab" "org.gnome.clocks"
    "org.gnome.font-viewer" "com.mattjakeman.ExtensionManager" "io.github.realmazharhussain.GdmSettings"
    # System / utilities
    "com.github.tchx84.Flatseal" "io.github.flattool.Warehouse" "io.github.flattool.Ignition"
    "io.github.kolunmi.Bazaar" "io.missioncenter.MissionCenter" "io.github.dvlv.boxbuddyrs"
    "org.fedoraproject.MediaWriter" "org.raspberrypi.rpi-imager" "com.github.qarmin.czkawka"
    "com.github.hluk.copyq" "io.github._0_don.clippy" "com.saivert.pwvucontrol" "io.github.dimtpap.coppwr"
    "io.github.nozwock.Packet" "app.drey.Warp" "com.belmoussaoui.Obfuscate" "org.keepassxc.KeePassXC"
    "io.github.getnf.embellish" "org.gustavoperedo.FontDownloader" "org.openrgb.OpenRGB"
    "io.github.nokse22.Exhibit" "com.github.finefindus.eyedropper"
    # Internet / communication
    "org.mozilla.firefox" "org.mozilla.thunderbird_esr" "io.github.ungoogled_software.ungoogled_chromium"
    "com.discordapp.Discord" "com.slack.Slack" "us.zoom.Zoom" "com.rustdesk.RustDesk"
    "org.remmina.Remmina" "io.github.totoshko88.RustConn" "org.qbittorrent.qBittorrent"
    "com.prof18.feedflow" "de.schmidhuberj.tubefeeder" "com.blockstream.Green"
    # Productivity / docs
    "org.libreoffice.LibreOffice" "md.obsidian.Obsidian" "com.logseq.Logseq" "org.b3log.siyuan"
    "net.ankiweb.Anki" "com.calibre_ebook.calibre" "org.kde.okular" "com.github.jeromerobert.pdfarranger"
    "org.gnucash.GnuCash" "com.github.horaciodrs.tradesim" "me.sergiotarxz.JapaChar" "net.scribus.Scribus"
    # Development
    "dev.zed.Zed" "org.kde.kate" "org.wezfurlong.wezterm" "com.rioterm.Rio" "io.podman_desktop.PodmanDesktop"
    "sh.loft.devpod" "cc.arduino.IDE2" "org.fritzing.Fritzing" "org.pgadmin.pgadmin4"
    "org.sqlitebrowser.sqlitebrowser" "io.github.ellie_commons.sequeler" "com.jeffser.Alpaca"
    "com.daniel15.wcc"
    # Graphics / 3D / video
    "org.gimp.GIMP" "org.inkscape.Inkscape" "org.kde.krita" "com.github.PintaProject.Pinta"
    "com.github.libresprite.LibreSprite" "org.darktable.Darktable" "org.blender.Blender"
    "org.freecad.FreeCAD" "org.openscad.OpenSCAD" "com.obsproject.Studio" "fr.handbrake.ghb"
    "com.makemkv.MakeMKV" "io.github.jliljebl.Flowblade" "org.kde.subtitlecomposer"
    # Media players
    "org.videolan.VLC" "io.mpv.Mpv" "io.bassi.Amberol" "org.atheme.audacious"
    "org.strawberrymusicplayer.strawberry" "com.ylsoftware.qmmp.Qmmp" "io.github.htkhiem.Euphonica"
    "org.jellyfin.JellyfinDesktop" "cafe.avery.Delfin" "io.m51.Gelly" "com.mtkennerly.madamiru"
    # Music production
    "org.audacityteam.Audacity" "org.musescore.MuseScore" "ar.com.tuxguitar.TuxGuitar"
    "org.rncbc.qjackctl" "org.jacktrip.JackTrip" "online.supercollider.SuperCollider"
    "info.puredata.Pd-extended" "net.purrdata.PurrData" "org.jjazzlab.JJazzLab" "org.tildearrow.furnace"
    "com.github.reduz.ChibiTracker" "dev.bragefuglseth.Fretboard" "dev.ters.Chordcat"
    "com.gitlab.azymohliad.Qwertone" "net.sf.nootka"
    # Games / emulation
    "com.valvesoftware.Steam" "com.usebottles.bottles" "org.libretro.RetroArch" "re.sonny.Retro"
    "net._86box._86Box" "net.sf.VICE" "org.openmsx.openMSX" "com.exok.Celeste64"
    "ca.victorz.acr.AssaultCubeReloaded" "gg.tesseract.Tesseract" "net.pistegamez.PekkaKana2"
    "net.warsow.Warsow" "org.alienarena.alienarena" "org.supertuxproject.SuperTux"
    "org.tuxfamily.StuntRally" "org.xonotic.Xonotic"
  ];

  system.stateVersion = "26.05"; # set to the release you install with; never change afterwards
}
