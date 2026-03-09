{ config, ... }:
let
  cfg = config.services.stalwart-list-mgr;
  domain = "list.${baseDomain}";
  baseDomain = config.networking.domain;
  smtpHost = config.networking.fqdn;
  tlsKey = "${config.security.acme.certs."${baseDomain}".directory}/key.pem";
  tlsCert = "${config.security.acme.certs."${baseDomain}".directory}/fullchain.pem";
in
{
  networking.hosts."127.0.0.1" = [ domain ];
  networking.hosts."::1" = [ domain ];

  sops.secrets = {
    "stalwart-list-mgr/apikey".owner = "root";
    "stalwart-list-mgr/smtppass".owner = "root";
  };

  services.stalwart-list-mgr = {
    enable = false;
    baseUrl = "https://list.mainlining.org";
    listName = "Mainlining.org";
    smtpHost = smtpHost;
    smtpReplyTo = "admins@mainlining.org";
    smtpUsername = "no-reply@mainlining.org";
    principalUrl = "https://${smtpHost}/api/principal/linux";
    stalwartKeyFile = config.sops.secrets."stalwart-list-mgr/apikey".path;
    smtpPasswordFile = config.sops.secrets."stalwart-list-mgr/smtppass".path;
    port = "8081";
  };

  services.caddy.virtualHosts = {
    "https://${domain}".extraConfig = ''
      tls ${tlsCert} ${tlsKey}
      respond "This site has been disabled temporarily" 403
    '';
  };
}
