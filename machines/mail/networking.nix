{ lib, ... }:
{
  networking = {
    useDHCP = lib.mkForce false;
    useNetworkd = true;
  };

  systemd.network = {
    enable = true;
    networks."10-wan" = {
      matchConfig.Name = "enp1s0";
      linkConfig.RequiredForOnline = "routable";
      DHCP = "ipv4";
      address = [ "2a01:4f8:1c1b:941a::1/64" ];
      gateway = [ "fe80::1" ];
      dns = [
        "9.9.9.10"
        "2620:fe::10"
        "149.112.112.10"
        "2620:fe::fe:10"
      ];
      networkConfig = {
        IPv6AcceptRA = false;
      };
      dhcpV4Config = {
        UseDNS = false;
      };
    };
  };
}
