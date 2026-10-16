{ config, pkgs, extra-packages ? [],
  extra-files ? {},
  emacs ? pkgs.emacs, enable_fontconfig ? false }:
with rec {
  # Link some dotfiles to allow editing in place.
  link = config.lib.file.mkOutOfStoreSymlink;

  pinTarballGithub = { version, name, owner, sha256 }:
    fetchTarball {
      name = "${name}-${version}";
      url = "https://github.com/${owner}/${name}/archive/${version}.tar.gz";
      inherit sha256;
    };

  # master from 2026-10-15:
  nixpkgs-master = pinTarballGithub {
    version = "f1e2193";
    owner = "NixOS";
    name = "nixpkgs";
    sha256 = "15vj7i2n0gyqxqvnci9l7x6n7kldqd9cfg7xamblfppnghihvffb";
  };
  pkgs-master = (import nixpkgs-master {});
};

{
  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";
  home.stateVersion = "23.11";

  home.packages = [
    pkgs.ruby
    # pkgs.python3 # python doesn't really work in nix
    pkgs.ncurses
    pkgs.less # much newer than Ubuntu version; supports my terminals
    pkgs.git # again for terminal support
    pkgs.tmux
    pkgs.ispell
    pkgs.nix
    pkgs.oath-toolkit
    pkgs-master.codex
    ((import ./packages/config-version.nix) pkgs)
    ((import ./my-scripts.nix) pkgs)
    (emacs.pkgs.withPackages (epkgs: with epkgs; [
      use-package
      nix-mode
      bind-key
      color-theme-sanityinc-solarized
      multiple-cursors
      expand-region
      wgrep
      # this seems to stall compilation forever on my server
      # markdown-mode
      ergoemacs-mode
      bash-completion
      clipetty
      coterm
      php-mode
      graphviz-dot-mode
      basic-mode
      lua-mode
    ]))
  ] ++ extra-packages;

  home.file = {
    ".nethackrc".source = dotfiles/nethackrc;
    ".bashrc".source = dotfiles/bashrc.sh;
    ".profile".source = dotfiles/profile.sh;
    ".irbrc".source = dotfiles/irbrc;
    ".tmux.conf".source = dotfiles/tmux.conf;
    ".emacs.d/init.el".source = link dotfiles/init.el;
    ".emacs.d/custom_file.el".source = link dotfiles/custom_file.el;
    ".config/htop/htoprc".source = dotfiles/htoprc;
    ".config/micro/settings.json".source = dotfiles/micro-settings.json;
    ".local/share/Anki2/gldriver6".source = dotfiles/anki-gldriver6;
  } // extra-files;

  # This seems silly. Is there a better way to get NIX_PATH set?
  home.sessionVariables = {
    NIX_PATH = builtins.getEnv "NIX_PATH";
  };

  fonts.fontconfig.enable = enable_fontconfig;

  # Possibly required for some things like uv to magically work
  # home.programs.nix-ld.enable = true;
}
