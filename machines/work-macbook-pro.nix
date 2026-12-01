{ config, lib, pkgs, currentSystemUsername, ... }: {
  home-manager.users.${currentSystemUsername}.programs.thunderbird.enable = false;
  imports = [
    ./darwin-shared.nix
  ];

  # Set in Sept 2024 as part of the macOS Sequoia release.
  system.stateVersion = 5;

  # Desktop apps. Shared apps are in users/conor/darwin.nix.
  homebrew = {
    taps = [];
    brews = [
      "lnav"
      "mongosh"
      "mongodb-atlas-cli"
      "nvm"
      "shellcheck"
      "ssh-copy-id"
      "telnet"
      "tfenv"
      "watch"
      "wget"
      "cloudflare/cloudflare/cf-terraforming"
      "mongodb/brew/mongodb-database-tools"
    ];
    casks = [
      "dbeaver-community"
      "aerospace"
    ];
  };
}
