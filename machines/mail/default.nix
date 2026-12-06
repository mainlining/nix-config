{
  pkgs,
  modulesPath,
  inputs,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    (modulesPath + "/profiles/qemu-guest.nix")
    ./services
    ./disk-config.nix
    ./networking.nix
    ../common.nix
  ];

  sops.defaultSopsFile = "${inputs.self}/secrets/host-mail.yaml";

  boot = {
    kernel.sysctl = {
      # Reboot in case we panic
      "kernel.panic" = 60;
      "kernel.hung_task_panic" = true;
    };

    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHhLt6Wtr7l1OW0L42YzJipnaorS/umnU8LZSC+9bjsV aelin@travitia.xyz"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAVyRhYr6ZJdY3wAlHJzC6yHrzW1he8QNmo/OmYhEbaG david-w.eu"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKLUulzNJVNlA2u9uuWyoMK/VpZ0AlxUbaZWKspxDBIr danila@jiaxyga.org"
  ];

  networking = {
    hostName = "mail";
    domain = "mainlining.org";
  };
}
