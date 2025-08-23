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

  sops.defaultSopsFile = "${inputs.self}/secrets/secrets-mail.yaml";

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
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICyOP9/jMY8k/jsXm0y5p7S5YdU1kq61OjKybH/EVh6d adomerle@nixos"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHhLt6Wtr7l1OW0L42YzJipnaorS/umnU8LZSC+9bjsV adrian@travitia.xyz"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP+HHP+nC6vrDwqEbTgiNhFnaqD3WEBgZMq7FUPWV0Ls david@david-w.eu"
    "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDS1LpXMno6uPSljPzLq7AlEl9yNum1Hx3YK347GpSYOZw6+5ZV2+Pa3N0fY5M/R1jmFuqtchsUIXk1UnZxgr1TnDlSDt/rOnyExj7BipbW+mL1OlbF9yXr84RGnX+XwifNCD2ct7uO6XhmW3tQLCI5qks63f5Pq3AxyGpwTQsqq1o7lXeNtiXzl8JDbDhsWabueHKkDqkDAbCVfXftYKx5EAna8ws1R/lRyiMrAcUHaDK205btqx7kp+nei2i9I3MBuTJuvo3hGUzdW69y4zE6hRk1afJJWaGWtVhL4IsAfF5d0kAe1SeUUnfBIP1xYslJNGsxsU6WJMbx4uZkwMZ3LLPUngslvB6uzgYdGxWiDWI+H2AdsP7asJoZdmAOBZZg5aPKzsGHhLv3MMN+khf2WJeI/1EtqMgN7MBE0NmtKu8Zhz/dQhq86sWtfO+W+BXpFwHJe5b/Km6whFbCNCnt+lA+Gc1Yf/z+akQYXGA7UN97LZLs7yGRxmLG2H5iFfeJ3rsJzXnfZi8YdSPXNcfX+AD/wra4NdewP7brdED8vYsEGXNkS/4B3rmUyJAGbIYxYw0JyY785aqY4KNmctMb2F/M84xC6RhFD5uWV8Y7aqmUDlnTqD69jxFYYoD2g505DivAmSlVHoJnTEPDyGRK286o19Kb85i7Nf+X2zH2Mw== danila@jiaxyga.com"
  ];

  networking.hostName = "mail";
}
