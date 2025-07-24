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

  services.caddy = {
    enable = true;
    globalConfig = ''
      admin off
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
