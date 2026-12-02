{ inputs, currentSystemName, ... }:

{ config, lib, pkgs, pkgs-unstable, legacy-dotfiles, hunk, ... }:

let
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;

  username = "conor";

  shellAliases = {
    rebuild = "task -d ~/nixos-config switch";
    nixclean = "task -d ~/nixos-config clean";
    ".." = "cd ..";
    "..." = "cd ../..";
    "...." = "cd ../../..";
    "....." = "cd ../../../..";
    dl = "cd ~/Downloads";
    dt = "cd ~/Desktop";
    p = "cd ~/projects";
    ss = "cd ~/Documents/screenshots";
    vim = "nvim";
    gs = "jj st";
    dm = "hunk diff main @";
    gshow = "git show";
    gshowf = "git show --name-only";
    sshconfig = "vim ~/.ssh/config";
    list-hardware-keys = "ykman fido credentials list";
    get-age-from-yk = "age-plugin-yubikey --identity >> ~/.config/sops/age/keys.txt";

  } // (if isLinux then {
    # Two decades of using a Mac has made this such a strong memory
    # that I'm just going to keep it consistent.
    pbcopy = "xclip -selection clipboard";
    pbpaste = "xclip -selection clipboard -o";
    zed = "zeditor";
  } else {});

in {
  imports = [ ./nvim ];

  # Home-manager 22.11 requires this be set. We never set it so we have
  # to use the old state version.
  home.stateVersion = "18.09";

  #---------------------------------------------------------------------
  # Secrets
  # #---------------------------------------------------------------------
  # sops = {
  #   defaultSopsFile = ./secrets.enc.yaml;
  #   age.sshKeyPaths = [ "${config.home.homeDirectory}/.ssh/nixbook-sops" ];
  #     secrets = {
  #       "syncthing/key" = { };
  #       "syncthing/cert" = { };
  #       "syncthing/password" = { };
  #     };
  # };

  #---------------------------------------------------------------------
  # Files
  #---------------------------------------------------------------------


  home.file = {
    ".face".source = ./icon.png;
    "dotfiles".source = "${legacy-dotfiles}";
    "/var/lib/AccountService/icons/${username}/icon.png".source = ./icon.png;
  };


  # # Disabled for now since we mismatch our versions. See flake.nix for details.
  # home.enableNixpkgsReleaseCheck = false;
  #---------------------------------------------------------------------
  # Packages
  #---------------------------------------------------------------------
  home.packages = [
    inputs.hunk.packages.${pkgs.stdenv.hostPlatform.system}.hunk
    pkgs.fzf
    pkgs.yubikey-manager
    pkgs.age
    pkgs.age-plugin-yubikey
    pkgs.ssh-to-age
    pkgs.openssh
    pkgs.fd
    pkgs.ripgrep
    pkgs.sops
    pkgs.bat
    pkgs.yazi
    pkgs.obsidian
    pkgs.nodejs_22
    pkgs.go-task
    pkgs.gcc
    pkgs.starship
    pkgs.terraform
    pkgs.ijq
    pkgs.jq
    pkgs.ansible
    pkgs.jujutsu
    pkgs.terraform-ls
    pkgs.jetbrains-mono
    pkgs.monaspace
    pkgs.nerd-fonts.symbols-only
    pkgs.awscli2
  ] ++ (if isLinux then [
    pkgs.zed-editor
    pkgs.age
    pkgs.gnupg
    pkgs.pinentry-curses
  ] else []);
  #---------------------------------------------------------------------
  # Env vars and dotfiles
  #---------------------------------------------------------------------

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
  ] ++ (if isDarwin then [
    "/opt/homebrew/bin"
    # The Ghostty cask doesn't link a `ghostty` binary onto PATH.
    "/Applications/Ghostty.app/Contents/MacOS"
  ] else []);



  home.sessionVariables = {
    LANG = "en_US.UTF-8";
    LC_CTYPE = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    EDITOR = "nvim";
    VISUAL = "nvim";
    # TODO: Fix prompt sourcing with dotfiles
    DOTFILES = "$HOME/dotfiles";
    # BITWARDEN_SSH_AUTH_SOCK = "/custom/path/to/bitwarden.sock";
    SSH_AUTH_SOCK = "$HOME/.bitwarden-ssh-agent.sock";

  } // (if isDarwin then {
    # See: https://github.com/NixOS/nixpkgs/issues/390751
    DISPLAY = "nixpkgs-390751";
  } else {});

  xdg = {
    enable = true;
    configFile = {
      "jj/config.toml".text = builtins.readFile ./jj-config.toml;
      "jj/conf.d/personal.toml".text = builtins.readFile ./jj-personal.toml;
      # "jj/conf.d/work.toml".text = builtins.readFile ./jj-work.toml;
      "zsh/functions.sh".text = builtins.readFile ./functions.sh;
      "starship.toml".text = builtins.readFile ./starship.toml;
      "zed/settings.json".text = builtins.readFile ./zed-settings.json;
      "zed/keymap.json".text = builtins.readFile ./zed-keymaps.json;
      "hunk/config.toml".text = builtins.readFile ./hunk-config.toml;
    } // (if isDarwin then {
      # Rectangle.app. This has to be imported manually using the app.
      "rectangle/RectangleProConfig.json".text = builtins.readFile ./RectangleProConfig.json;
      "ghostty/config".text = builtins.readFile ./ghostty.darwin;
    } else {}) // (if isLinux then {
      "ghostty/config".text = builtins.readFile ./ghostty.linux  ;
    } else {});
  };

#
  #---------------------------------------------------------------------
  # Programs
  #---------------------------------------------------------------------

  programs.gpg.enable = !isDarwin;

  programs.zed-editor = {
    enable = true;
    # On macOS Zed is installed via the Homebrew cask; only manage config here.
    package = if isDarwin then null else pkgs.zed-editor;
  };

  fonts.fontconfig.enable = lib.mkIf isLinux true;

  # VCS - JJ
  programs.jujutsu = {
    enable = true;
    # settings = {
    # };
  };
  programs.thunderbird = {
    enable = lib.mkDefault true;
    profiles.default.isDefault = true;
  };
  # Email
  # Personal mail accounts are disabled on the work Mac. This also keeps
  # home-manager from generating `sendemail.*` entries in the git config.
  accounts.email.accounts = lib.mapAttrs (_: account: account // {
    enable = currentSystemName != "work-macbook-pro";
  }) {
    # TODO: Better password setup
    "conor@conormanning.com" = {
      primary = true;
      address = "conor@conormanning.com";
      userName = "conor@conormanning.com";
      realName = "Conor Manning";
      flavor = "plain";
      imap = {
        host = "witcher.mxrouting.net";
        port = 993;
        tls.enable = true;
      };
      thunderbird = {
        enable = config.programs.thunderbird.enable;
        profiles = [ "default" ];
      };
      signature = {
        text =  ''
          Conor Manning (He/Him)
          conormanning.com
        '';
      };
    };
    "conormanning13@gmail.com" = {
      address = "conormanning13@gmail.com";
      userName = "conormanning13@gmail.com";
      realName = "Conor Manning";
      flavor = "gmail.com";
      thunderbird = {
        enable = config.programs.thunderbird.enable;
        profiles = [ "default" ];
      };
    };
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.bash = {
    enable = true;
    shellOptions = [];
    historyControl = [ "ignoredups" "ignorespace" ];
    initExtra = builtins.readFile ./bashrc;
    shellAliases = shellAliases;
  };

  programs.zsh = {
    enable = true;
    defaultKeymap = "emacs";
    shellAliases = shellAliases;
    dotDir = "${config.xdg.configHome}/zsh";
    history.size = 10000;
    history.ignoreAllDups = true;
    history.path = "$HOME/.zsh_history";
    history.ignorePatterns = ["rm *" "pkill *" "cp *"];
    initContent = builtins.readFile ./zshrc;
  };

  programs.git = {
    enable = true;
    settings = {
      branch.autosetuprebase = "always";
      color.ui = true;
      core.askPass = ""; # needs to be empty to use terminal for ask pass
      # credential.helper = "store"; # want to make this more secure
      github.user = "conorwithonen";
      init.defaultBranch = "main";
      aliases = {
        unstage = "reset HEAD --";
        last = "log -1 HEAD";
      };
    } // lib.optionalAttrs (currentSystemName != "work-macbook-pro") {
      # Personal identity is only tracked on personal machines. On the work
      # Mac, identity comes from untracked ~/.gitconfig (includeIf -> ~/.gitconfig-work).
      user.name = "Conor Manning";
      user.email = "conormanning13@gmail.com";
    };
  };

  # Browser
  programs.firefox = {
    enable = true;
    configPath = "${config.xdg.configHome}/mozilla/firefox";

    profiles.default = {
      id = 0;
      name = "default";
      isDefault = true;
     	settings = {
     	  "browser.startup.homepage"      = "about:blank";
        "extensions.autoDisableScopes" = 0;

        # Dark UI + dark content
        "extensions.activeThemeID" = "firefox-compact-dark@mozilla.org";
        "layout.css.prefers-color-scheme.content-override" = 0;

        # RFP forces light, so use granular protection instead
        "privacy.resistFingerprinting" = false;
        "privacy.fingerprintingProtection" = true;
        "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme";
     	};
      extensions = {
        packages = with pkgs.firefoxAddons; [
          bitwarden-password-manager
        ];
      };
    };
  	policies = {
     DisableTelemetry = true;
     DisablePocket = true;
     EnableTrackingProtection = {
       Value = true;
       Locked = true;
       Cryptomining = true;
       Fingerprinting = true;
     };
  	};
  };


  # Yazi
  programs.yazi = {
    enable = true;
    flavors = {
      kanagawa = pkgs.fetchFromGitHub {
        owner = "dangooddd";
        repo = "kanagawa.yazi";
        rev = "04985d12842b06bdb3ad5f1b3d7abc631059b7f5";
        hash = "sha256-Yz0zRVzmgbrk0m7OkItxIK6W0WkPze/t09pWFgziNrw=";
      };
    };
    shellWrapperName = "y";
    settings = {
      theme.dark = "kanagawa";
      mgr = {
        show_hidden = true;
        sort_dir_first = false;
        sort_by = "mtime";
        sort_reverse = true;
        linemode = "mtime";
      };
    };
  };

  # Notes
  programs.obsidian = {
    enable = true;
    package = pkgs.obsidian;
    defaultSettings.app = {
      vimMode = true;
      alwaysUpdateLinks = true;
      showRibbon = true;
      newFileLocation = "folder";
      attachmentFolderPath = "_assets";
      showUnsupportedFiles = false;
      promptDelete = false;
      propertiesInDocument = "visible";
      newFileFolderPath = "Intake";
    };
    vaults = {
      notes = {
        enable = true;
        target = "Notes-Synced";
        };
      };
    };
}
