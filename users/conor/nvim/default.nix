{ config, pkgs, ... }:
let
  telescope-jj-nvim = pkgs.vimUtils.buildVimPlugin {
    pname = "telescope-jj.nvim";
    version = "unstable";
    src = pkgs.fetchFromGitHub {
      owner = "zschreur";
      repo = "telescope-jj.nvim";
      rev = "0a2a928dc873d98cb8edddef1c9f7c63d4fbbf2d";
      hash = "sha256-/QGQ+IymArSH9lhEpef8MZ5OKNOxAOJ8oqXeRpG2chA=";
    };
    dependencies = with pkgs.vimPlugins; [
      telescope-nvim
      plenary-nvim
    ];
    nvimSkipModules = [ "telescope-jj.conflicts.test" ];
  };
in
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withRuby = false;
    withPython3 = false;

    # Plugins come from nixpkgs and are placed on the packpath automatically
    plugins = with pkgs.vimPlugins; [
      kanagawa-nvim
      telescope-jj-nvim
      (nvim-treesitter.withPlugins (p: [
        p.nix
        p.lua
        p.hcl
        p.terraform
        p.yaml
        p.json
        p.bash
        p.markdown
      ]))
      telescope-nvim
      plenary-nvim
      lualine-nvim
      gitsigns-nvim
      nvim-web-devicons # Required for statusline icons
      markview-nvim
    ];

    # Available on nvim's PATH only (not globally)
    extraPackages = with pkgs; [
      ripgrep
      fd
      nil                    # nix LSP
      terraform-ls
      lua-language-server
    ];
    initLua = builtins.readFile ./init.lua;
  };

  # Live-editable symlink: Lua changes apply without a rebuild.
  # Adjust the path to wherever the repo is checked out.
  xdg.configFile."nvim/lua".source = config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/nixos-config/users/conor/nvim/lua";
}
