{ config, ... }:

let
  baseDomain = config.networking.domain;

  tlsKey = "${config.security.acme.certs."${baseDomain}".directory}/key.pem";
  tlsCert = "${config.security.acme.certs."${baseDomain}".directory}/fullchain.pem";
in
{
  networking.firewall = {
    allowedTCPPorts = [
      80
      443
    ];
    # For HTTP/3
    allowedUDPPorts = [
      80
      443
    ];
  };

  systemd.services.caddy = {
    serviceConfig.SupplementaryGroups = [ "acme" ];
  };

  security.acme.defaults.reloadServices = [ "caddy.service" ];

  services.caddy = {
    enable = true;
    globalConfig = ''
      auto_https disable_certs
    '';
    virtualHosts = {
      "https://*.${baseDomain}".extraConfig = ''
        tls ${tlsCert} ${tlsKey}
        redir * https://${baseDomain}/ temporary
      '';
    };
  };
}
