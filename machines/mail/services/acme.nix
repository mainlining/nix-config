{ config, ... }:

let
  baseDomain = config.networking.domain;
in
{
  sops.secrets."cloudflare/apikey".owner = "acme";

  security.acme = {
    acceptTerms = true;
    defaults.email = "acme@${baseDomain}";
    defaults.dnsResolver = "9.9.9.9:53";
    certs.${baseDomain} = {
      extraDomainNames = [ "*.${baseDomain}" ];
      dnsProvider = "cloudflare";
      credentialFiles = {
        "CF_DNS_API_TOKEN_FILE" = config.sops.secrets."cloudflare/apikey".path;
      };
    };
  };
}
