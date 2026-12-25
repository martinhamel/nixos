# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running 'nixos-help').

{ config, pkgs, lib, ... }:

{
imports = [
  # Include the results of the hardware scan.
  ./hardware-configuration.nix
];

# ==========================================================================
#  Boot & firmware
# ==========================================================================
boot.loader.systemd-boot.enable = true;
boot.loader.efi.canTouchEfiVariables = true;

# Correctif gel de l'écran interne (eDP-1) après veille sur Framework 13 (Ryzen AI 300 / Strix Point).
# Bug de négociation PSR / panel replay de l'amdgpu (dmcub => flip_done timed out).
# 0x410 = dc_disable_psr (0x10) + dc_disable_replay (0x400). Valeur recommandée par Framework :
# https://knowledgebase.frame.work/en_us/psr-display-flicker-workaround-for-linux-sjtkb7vml
boot.kernelParams = [ "amdgpu.dcdebugmask=0x410" ];

hardware.enableAllFirmware = true;

# ==========================================================================
#  Matériel : graphique (AMD)
# ==========================================================================
hardware.graphics = {
  enable = true;
  enable32Bit = true;
  extraPackages = with pkgs; [
    rocmPackages.clr.icd
  ];
};
services.xserver.videoDrivers = [ "amdgpu" ];

# ==========================================================================
#  Bluetooth
# ==========================================================================
hardware.bluetooth = {
  enable = true;
  powerOnBoot = true;
};

# ==========================================================================
#  Réseau
# ==========================================================================
networking.hostName = "nixos";
networking.networkmanager.enable = true;
networking.firewall.allowedTCPPorts = [ 3000 8010 ];
services.resolved.enable = true;
# networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

# Configure network proxy if necessary
# networking.proxy.default = "http://user:password@proxy:port/";
# networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

# ==========================================================================
#  Localisation & langues
# ==========================================================================
i18n.defaultLocale = "fr_FR.UTF-8";
i18n.extraLocaleSettings = {
  LC_IDENTIFICATION = "fr_FR.UTF-8";
  LC_MEASUREMENT    = "fr_FR.UTF-8";
  LC_MONETARY       = "fr_FR.UTF-8";
  LC_NAME           = "fr_FR.UTF-8";
  LC_NUMERIC        = "fr_FR.UTF-8";
  LC_PAPER          = "fr_FR.UTF-8";
  LC_TELEPHONE      = "fr_FR.UTF-8";
  LC_TIME           = "fr_FR.UTF-8";
};

services.gvfs.enable = true;

# Clavier X11
services.xserver.xkb = {
  layout = "us";
  variant = "altgr-intl";
};

# Clavier console
console.keyMap = "us";

# AltGr en touche "one-shot" : un appui bref arme le niveau 3 pour la
# frappe suivante seulement (é = AltGr puis e, sans maintenir AltGr).
# Un appui maintenu continue de fonctionner comme un AltGr normal.
# `altgr` est la couche interne de keyd, associée au modificateur AltGr.
#
# Les appuis successifs sur AltGr choisissent un accent mort :
#   1 appui  : aigu          (é, á, … = AltGr puis voyelle)
#   2 appuis : grave         (è = AltGr AltGr puis e)
#   3 appuis : circonflexe   (ê = AltGr ×3 puis e)
#   4 appuis : tréma         (ë = AltGr ×4 puis e)
# Un 5e appui reboucle sur l'aigu.
#
# L'accent n'est émis qu'au moment de la lettre : c'est ce qui permet
# d'attendre le bon nombre d'appuis. Les accords `G-...` visent les
# touches mortes du niveau 3 de us(altgr-intl) :
#   G-grave = dead_grave, G-6 = dead_circumflex,
#   G-S-apostrophe = dead_diaeresis.
# (En disposition fr-ca — 2e groupe — ces accords ne tombent pas sur les
# mêmes touches mortes ; les accents par appuis y sont donc sans effet.)
services.keyd = let
  accents = {
    grave = {
      mort = "G-grave";
      lettres = [ "a" "e" "i" "o" "u" ];
    };
    circonflexe = {
      mort = "G-6";
      lettres = [ "a" "e" "i" "o" "u" ];
    };
    trema = {
      mort = "G-S-apostrophe";
      lettres = [ "a" "e" "i" "o" "u" "y" ];
    };
  };

  # Une couche par accent, plus une variante « +shift » pour les
  # majuscules. `suivant` est la couche atteinte à l'appui suivant.
  couche = nom: suivant: let
    a = accents.${nom};
    minuscules = lib.genAttrs a.lettres (l: "macro(${a.mort} ${l})");
    majuscules = lib.genAttrs a.lettres (l: "macro(${a.mort} S-${l})");
  in {
    "accent_${nom}" = minuscules // {
      altgr = "swap(${suivant})";
      space = "macro(${a.mort} space)";
    };
    "accent_${nom}+shift" = majuscules // {
      space = "macro(${a.mort} space)";
    };
  };
in {
  enable = true;
  keyboards.default = {
    ids = [ "*" ];
    settings =
      {
        main.rightalt = "oneshot(altgr)";
        altgr.altgr = "swap(accent_grave)";
      }
      // couche "grave" "accent_circonflexe"
      // couche "circonflexe" "accent_trema"
      // couche "trema" "altgr";
  };
};

# ==========================================================================
#  Affichage & session graphique (niri + dms + greetd)
  # ==========================================================================
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  programs.dux-shell = {
    enable = true;
    systemd.enable = true;
  };

  programs.dux-calendar = {
    enable = true;
    systemd.enable = true;
  };

  # danksearch avec dms
  programs.dux-search.enable = true;

  # Gestionnaire de fichiers Dux Files + boîte de dialogue portail
  programs.dux-files = {
    enable = true;
    systemd.enable = true;
    portal.enable = true;
  };

  xdg.mime.defaultApplications."inode/directory" = [ "dev.duxlabs.files.desktop" ];
  xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [ "dfiles" "gtk" ];

  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
  };

  # Désactive le lecteur d'empreintes uniquement pour l'écran de connexion
  security.pam.services.greetd.allowNullPassword = true;
  security.pam.services.greetd.fprintAuth = false;
  security.pam.services.login.fprintAuth = false;


  # ==========================================================================
  #  Son (PipeWire)
  # ==========================================================================
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    # media-session.enable = true;
  };

  # ==========================================================================
  #  Utilisateur
  # ==========================================================================
  users.users.martin = {
    isNormalUser = true;
    description = "Martin Hamel";
    extraGroups = [ "networkmanager" "wheel" "video" "audio" ];
    shell = pkgs.fish;

    subUidRanges = [{ startUid = 100000; count = 65536; }];
    subGidRanges = [{ startGid = 100000; count = 65536; }];
  };

  users.users.sarah = {
    isNormalUser = true;
    description = "Sarah";
    shell = pkgs.fish;
  };

  # ==========================================================================
  #  Programmes & profils
  # ==========================================================================
  programs.steam.enable = true;
  programs.nix-ld.enable = true;

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  programs.firefox = {
    enable = true;
    # Installe les paquets de langue directement via Nix
    languagePacks = [ "fr" "en-US" ];
    # Force les paramètres linguistiques de Firefox
    preferences = {
      "intl.locale.requested" = "fr,en-US";
      "intl.accept_languages" = "fr-fr,en-us,en";
    };
  };

  programs.fish.enable = true;

  programs.direnv = {
    enable = true;
    # Intégration optimisée pour Nix (met en cache les environnements pour que ce soit instantané)
    nix-direnv.enable = true;
  };

  programs.git = {
    enable = true;
    config = {
      user = {
        name = "Martin Hamel";
        email = "martin@ma4s.org";
      };
      init = {
        defaultBranch = "main"; # Fini "master" par défaut
      };
    };
  };

  programs.dconf = {
    enable = true;
    profiles.user.databases = [
      {
        settings = {
          "org/gnome/desktop/interface" = {
            cursor-theme = "Bibata-Modern-Classic";
            cursor-size = lib.gvariant.mkInt32 24;
          };
        };
      }
    ];
  };

  # ==========================================================================
  #  Paquets système
  # ==========================================================================
  environment.systemPackages = with pkgs; [
    # --- Bureautique ---
    pandoc
    papers
    eog

    # --- Navigation & Communication ---
    thunderbird
    proton-vpn

    # --- Multimédia ---
    ffmpeg
    frame
    eog

    # --- Outils système ---
    wget
    gdu # espace disque par répertoire
    wl-clipboard
    fwupd
    playerctl
    bluez
    brightnessctl
    xdg-utils
    grim
    slurp
    killall
    adwaita-icon-theme
    fuzzel
    swaylock
    xwayland-satellite
    fastfetch
    fetch
    btop
    jujutsu
    bemoji
    wtype
    alacritty
    fuzzel
    waybar
    android-tools

    # --- Développement : base ---
    gcc           # Requis par Tree-sitter pour compiler les parseurs
    gnumake
    ripgrep       # Essentiel pour la recherche de texte (Telescope)
    unzip
    curl
    typstwriter
    typst

    # --- Conteneurs ---
    podman-compose

    # --- Flatpak ---
    bazaar

    # --- Développement : langages & runtimes ---
    python3
    nodejs
    cargo
    rustc
    docker-language-server
    docker-compose-language-service

    # --- Développement : LSP & debuggers ---
    gettext
    rust-analyzer
    lldb
    nil
    nixd
    marksman
    typescript-language-server
    intelephense

    # --- Bases de données ---
    pgcli

    # --- Autres ---
    opencode
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    bibata-cursors
  ];

  # ==========================================================================
  #  Services
  # ==========================================================================
  services.upower.enable = true;
  services.fwupd.enable = true;
  services.flatpak.enable = true;
  services.fprintd.enable = true;

  services.languagetool = {
    enable = true;
    allowOrigin = "*";
  };

  virtualisation.podman = {
    enable = true;
    # Indispensable pour que les conteneurs d'un podman-compose puissent communiquer entre eux
    defaultNetwork.settings.dns_enabled = true;
  };

  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;
    environmentVariables = {
      HSA_OVERRIDE_GFX_VERSION = "11.5.0";
      OLLAMA_FLASH_ATTENTION = "0";
      OLLAMA_IGPU_ENABLE = "1";

      # 🚀 Vous pouvez doubler la limite en toute sécurité
      OLLAMA_CONTEXT_LENGTH = "32768";
    };
  };

  # ==========================================================================
  #  Maintenance & mise à jour
  # ==========================================================================
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  nix.gc = {
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 7d";
  };

  system.autoUpgrade = {
    enable = true;
    operation = "boot";
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # ==========================================================================
  #  Variables d'environnement globales
  # ==========================================================================
  environment.sessionVariables = {
    EDITOR = "nvim";
    XCURSOR_THEME = "Bibata-Modern-Classic";
    XCURSOR_SIZE = "24";
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  system.stateVersion = "25.11"; # Did you read the comment?
}
