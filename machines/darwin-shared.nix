{ config, lib, pkgs, ... }: {
  # We use proprietary software on this machine
  nixpkgs.config.allowUnfree = true;

  # Keep in async with vm-shared.nix. (todo: pull this out into a file)
  nix = {
    # We use the determinate-nix installer which manages Nix for us,
    # so we don't want nix-darwin to do it.
    enable = false;

    # We need to enable flakes
    extraOptions = ''
      experimental-features = nix-command flakes
      keep-outputs = true
      keep-derivations = true
    '';
  };

  # nix.enable = false means nix.gc.* / nix.optimise.* are unavailable, so we
  # run GC ourselves via launchd. Runs weekly (Sunday 03:00); if the Mac is
  # asleep, launchd runs it on wake. Deleting old generations also removes old
  # darwin-rebuild/home-manager generations, so keep the window reasonable.
  launchd.daemons.nix-gc = {
    command = "/nix/var/nix/profiles/default/bin/nix-collect-garbage --delete-older-than 7d";
    serviceConfig = {
      RunAtLoad = false;
      StartCalendarInterval = [ { Weekday = 0; Hour = 3; Minute = 0; } ];
      StandardOutPath = "/var/log/nix-gc.log";
      StandardErrorPath = "/var/log/nix-gc.log";
    };
  };
  launchd.daemons.nix-optimise = {
    command = "/nix/var/nix/profiles/default/bin/nix store optimise";
    serviceConfig = {
      RunAtLoad = false;
      StartCalendarInterval = [ { Weekday = 0; Hour = 4; Minute = 0; } ];
      StandardOutPath = "/var/log/nix-optimise.log";
      StandardErrorPath = "/var/log/nix-optimise.log";
    };
  };

  # zsh is the default shell on Mac and we want to make sure that we're
  # configuring the rc correctly with nix-darwin paths.
  programs.zsh.enable = true;
  programs.zsh.shellInit = ''
    # Nix
    if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
      . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
    fi
    # End Nix
    '';

  # Keep paths inherited from GUI terminals after Nix's configured paths.
  environment.systemPath = lib.mkAfter [ "\${PATH:-/usr/bin:/bin}" ];

  environment.shells = with pkgs; [ bashInteractive zsh ];
  environment.systemPackages = with pkgs; [
    # cachix
  ];
}
