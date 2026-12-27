{ pkgs, ... }:

{

  # setup flakes
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  # import hardware configuration
  # and neovim config
  imports = [
    ./hardware-configuration.nix
    ./neovim/root.nix
    ./ollama.nix
    # ./n8n.nix
  ];

  hardware.bluetooth.enable = true;

  # mount nvme
  fileSystems."/mnt/nvme" = {
    device = "/dev/nvme0n1p1";
    fsType = "ext4";
    options = [ "nofail" ];
  };

  # Bootloader.
  boot = {
    kernelModules = [ "rtsx_pci" ];
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
      efi.canTouchEfiVariables = true;
    };
  };

  networking = {
    hostName = "nixos"; # Define your hostname.
    # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

    # Enable networking
    networkmanager.enable = true;

    # setup hosts
    hosts = {
      "127.0.0.1" = [
        "app.north-west-publisher.org"
        "admin.north-west-publisher.org"
        "api.north-west-publisher.org"
        "data.north-west-publisher.org"
      ];
    };
  };

  # Set your time zone.
  time.timeZone = "America/Puerto_Rico";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "es_PR.UTF-8";
    LC_IDENTIFICATION = "es_PR.UTF-8";
    LC_MEASUREMENT = "es_PR.UTF-8";
    LC_MONETARY = "es_PR.UTF-8";
    LC_NAME = "es_PR.UTF-8";
    LC_NUMERIC = "es_PR.UTF-8";
    LC_PAPER = "es_PR.UTF-8";
    LC_TELEPHONE = "es_PR.UTF-8";
    LC_TIME = "es_PR.UTF-8";
  };

  # setup fonts
  fonts = {
    fontDir.enable = true;
    packages = with pkgs; [
      font-awesome
      nerd-fonts.fira-code
      nerd-fonts.fira-mono
      nerd-fonts.hack
      nerd-fonts.caskaydia-cove
      nerd-fonts.caskaydia-mono
      nerd-fonts.jetbrains-mono
      nerd-fonts.terminess-ttf
      nerd-fonts.im-writing
    ];
  };

  # Essential: Allow swaylock to verify your password via PAM
  security.pam.services.swaylock = { };

  # enable mongowm
  programs.mango.enable = true;

  services = {
    greetd = {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd mango";
          user = "greeter";
        };
      };
    };
    # Configure keymap in X11
    xserver.xkb = {
      layout = "us";
      variant = "altgr-intl";
      options = "caps:ctrl_modifier,compose:lalt";
    };
    # Enable CUPS to print documents.
    printing = {
      enable = true;
      # Install HPLIP with plugin support
      drivers = [ pkgs.hplipWithPlugin ];
    };
  };

  # enable console to use xkb settings
  console.useXkbConfig = true;

  # Optionally, enable Avahi for network printer discovery
  services.avahi.enable = true;
  services.avahi.nssmdns4 = true; # For IPv4 name resolution
  services.avahi.openFirewall = true; # Open firewall for printer discovery

  # Ensure USB printing works (optional, for USB connection)
  hardware.sane.enable = true; # Enables scanning support
  #hardware.usb.enahhle = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # fixes blutooth headset problem
  services.pipewire.wireplumber.extraConfig."10-disable-bt-autoswitch" = {
    "wireplumber.settings" = {
      "bluetooth.autoswitch-to-headset-profile" = false;
    };
  };

  # MZ-631M USB speaker bar: its firmware reports a bogus 0-0.39 dB volume range,
  # so PipeWire's slider pins the hardware mixer at 0. Use software volume instead
  # and leave the hardware mixer alone (it's set to 100% by the udev rule below).
  services.pipewire.wireplumber.extraConfig."51-mz631m-soft-mixer" = {
    "monitor.alsa.rules" = [
      {
        matches = [ { "device.name" = "~alsa_card.usb-MZ-631M_USB_Speaker_Bar*"; } ];
        actions.update-props = {
          "api.alsa.soft-mixer" = true;
        };
      }
    ];
  };

  # Set the MZ-631M's hardware playback and mic volume to 100% whenever it's plugged in.
  services.udev.extraRules = ''
    SUBSYSTEM=="sound", ACTION=="add", KERNEL=="controlC*", ATTRS{idVendor}=="3206", ATTRS{idProduct}=="0631", RUN+="${pkgs.alsa-utils}/bin/amixer -q -c %n cset name='PCM Playback Volume' 100,100", RUN+="${pkgs.alsa-utils}/bin/amixer -q -c %n cset name='PCM Playback Switch' on", RUN+="${pkgs.alsa-utils}/bin/amixer -q -c %n cset name='Mic Capture Volume' 100,100", RUN+="${pkgs.alsa-utils}/bin/amixer -q -c %n cset name='Mic Capture Switch' on"
  '';

  # Stop charging at 80%, start charging again below 75%
  systemd.services.battery-charge-threshold = {
    description = "Set battery charge thresholds";
    wantedBy = [
      "multi-user.target"
      "sleep.target"
    ];
    after = [
      "multi-user.target"
      "sleep.target"
    ];
    serviceConfig.Type = "oneshot";
    script = ''
      echo 75 > /sys/class/power_supply/BAT0/charge_control_start_threshold
      echo 80 > /sys/class/power_supply/BAT0/charge_control_end_threshold
    '';
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.ruahman = {
    isNormalUser = true;
    description = "ruahman";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
      "libvirtd"
      "podman"
      "incus-admin"
    ];
    # packages = with pkgs; [
    # ];
    shell = pkgs.nushell;
    #shell = pkgs.bash;
  };

  # Virtualization: KVM/QEMU via libvirt
  # virtualisation.libvirtd = {
  #   enable = true;
  #   qemu = {
  #     package = pkgs.qemu_kvm;
  #     runAsRoot = true;
  #     swtpm.enable = true; # emulated TPM 2.0 — required for Windows 11
  #   };
  # };

  # Let your user access USB devices and create VMs
  users.extraGroups.vboxusers.members = [ "ruahman" ];

  virtualisation = {
    docker = {
      enable = true;
    };
    podman = {
      enable = true;
    };
  };

  # virtualisation.incus = {
  #   enable = true;
  #   ui.enable = true;
  # };

  # Recommended: Incus's bridge networking works best with nftables
  networking.nftables.enable = true;

  # Let containers/VMs reach the host and the internet through the bridge
  networking.firewall.trustedInterfaces = [ "incusbr0" ];

  # allow dynamic link
  programs.nix-ld.enable = true;
  # programs.nix-ld.libraries = with pkgs; [
  #   libxkbcommon
  #   libGL
  #   fontconfig
  #   freetype
  #   wayland
  #   libx11
  #   libxcb
  #   libxcursor
  #   libxi
  #   libxrandr
  #   vulkan-loader
  #   libglvnd
  #   dbus
  # ];

  # virt-manager GUI
  programs.virt-manager.enable = true;

  # USB passthrough / redirection from the SPICE console
  virtualisation.spiceUSBRedirection.enable = true;

  # virt-manager
  users.groups.libvirtd.members = [ "ruahman" ];

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  #nixpkgs.config.allowUnsupportedSystem = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    adwaita-icon-theme

    claude-code
    herdr

    # raspbery pi imager
    rpi-imager

    # bootstick burner
    caligula

    nano
    git
    github-cli # provide authentication for git
    lazygit
    just

    hplipWithPlugin # HPLIP with proprietary plugins
    sane-backends # For scanning
    # xsane # Optional GUI scanner tool
    pass

  ];

  # cross desktop group (xdg)
  # desktop portals, enables screen share, etc???
  # xdg.portal.enable = true;
  # xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  xdg.portal = {
    enable = true;

    # Optional: ensure you have a fallback backend format (like GTK)
    # to handle the actual file picker rendering if your DE doesn't supply one.
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    # config.common.default = "*";

    config = {
      common = {
        default = [ "*" ];
      };
    };
  };

  # in case of nvidia
  environment.sessionVariables = {
    # disable hardware cursors, on some systems the cursor becomes invisable without it
    WLR_NO_HARDWARE_CURSORS = "1";
    # tell electron apps to use wayland
    NIXOS_OZONE_WL = "1";
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    # pinentryPackage = pkgs.pinentry-curses;
    pinentryPackage = pkgs.pinentry-qt;
  };

  programs.git = {
    enable = true;
    config = {
      init.defaultBranch = "main";
      user = {
        email = "ruahman@gmail.com";
        name = "ruahman";
        signingkey = "6E3E8A5A5474536DE97C8517B16222C030014149";
      };
      commit.gpgsign = true;
    };
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?

}
