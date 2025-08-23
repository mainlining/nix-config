{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../modules/packages-common.nix
  ];

  boot.tmp.cleanOnBoot = true;
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

  networking = {
    domain = "mainlining.org";
    useDHCP = lib.mkDefault true;
    firewall.filterForward = true;
    nftables.enable = true;
  };

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
  };

  nix = {
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    gc.automatic = true;
    gc.dates = "weekly";
    gc.options = "--delete-older-than 7d";
  };

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "aarch64-linux";

  system.stateVersion = "25.05";
}
