{ pkgs, ... }:

{
  programs = {
    git.enable = true;
    htop.enable = true;
    nano.enable = true;
    neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
    };
  };

  environment.systemPackages = with pkgs; [
    htop
    inetutils
    ncdu
    ripgrep
    rsync
    sops
    tmux
    openssl
    nh
  ];
}
