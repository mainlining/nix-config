{ config, lib, ... }:

let
  baseDomain = config.networking.domain;
  domain = config.networking.fqdn;

  tlsKey = "${config.security.acme.certs."${baseDomain}".directory}/key.pem";
  tlsCert = "${config.security.acme.certs."${baseDomain}".directory}/fullchain.pem";
in
{
  users = {
    groups.stalwart-pw = { };
    users.stalwart-pw = {
      isSystemUser = true;
      group = "stalwart-pw";
    };
  };

  sops.secrets = {
    "stalwart/pass".owner = "stalwart-mail";
    "stalwart/dbpass" = {
      owner = "stalwart-pw";
      group = "stalwart-pw";
      mode = "0440";
    };
  };

  networking.firewall = {
    allowedTCPPorts = [
      25
      465
      993
      4190
    ];
  };

  networking.hosts."127.0.0.1" = [ domain ];
  networking.hosts."::1" = [ domain ];

  systemd.services.stalwart-mail = {
    serviceConfig.SupplementaryGroups = [
      "acme"
      "stalwart-pw"
    ];
    requires = [ "postgresql.target" ];
    after = [ "postgresql.target" ];
  };

  systemd.services.postgresql-setup = {
    serviceConfig.SupplementaryGroups = [ "stalwart-pw" ];
    script = lib.mkAfter ''
      PASSWORD=$(cat ${config.sops.secrets."stalwart/dbpass".path})
      psql -tAc "ALTER USER \"stalwart-mail\" WITH PASSWORD '$PASSWORD';"
    '';
  };

  services.postgresql = {
    ensureDatabases = [ "stalwart-mail" ];
    ensureUsers = [
      {
        name = "stalwart-mail";
        ensureDBOwnership = true;
      }
    ];
  };

  services.stalwart-mail = {
    enable = true;
    settings = {
      config.local-keys = [
        "auth.*"
        "authentication.fallback-admin.*"
        "certificate.*"
        "cluster.*"
        "config.local-keys.*"
        "directory.*"
        "email.*"
        "http.*"
        "queue.*"
        "report.*"
        "resolver.*"
        "server.*"
        "!server.allowed-ip.*"
        "!server.blocked-ip.*"
        "session.*"
        "spam-filter.resource"
        "storage.blob"
        "storage.data"
        "storage.directory"
        "storage.fts"
        "storage.lookup"
        "store.*"
        "tracer.*"
        "webadmin.*"
      ];
      authentication.fallback-admin = {
        user = "admin";
        secret = "%{file:${config.sops.secrets."stalwart/pass".path}}%";
      };
      auth = {
        dmarc.verify = [
          {
            "if" = "local_port == 25";
            "then" = "strict";
          }
          { "else" = "disable"; }
        ];
        spf.verify = {
          ehlo = [
            {
              "if" = "listener = 'smtp'";
              "then" = "relaxed";
            }
            { "else" = "disable"; }
          ];
          mail-from = [
            {
              "if" = "listener = 'smtp'";
              "then" = "relaxed";
            }
            { "else" = "disable"; }
          ];
        };
      };
      session = {
        mta-sts = {
          mode = "enforce";
          max-age = "1h";
          mx = [
            baseDomain
            "*.${baseDomain}"
          ];
        };
        connect.greeting = "'Welcome to mainlining.org! :3'";
        data.limits.messages = 100;
      };
      store = {
        db.type = "postgresql";
        db.host = "localhost";
        db.database = "stalwart-mail";
        db.user = "stalwart-mail";
        db.password = "%{file:${config.sops.secrets."stalwart/dbpass".path}}%";
      };
      certificate.default = {
        cert = "%{file:${tlsCert}}%";
        private-key = "%{file:${tlsKey}}%";
        default = true;
      };
      http = {
        url = "protocol + '://${domain}:443'";
        use-x-forwarded = true;
        hsts = true;
        permissive-cors = false;
        allowed-endpoint = [
          {
            "if" = "starts_with(url_path, '/dav')";
            "then" = "404";
          }
          { "else" = "200"; }
        ];
      };
      server = {
        hostname = domain;
        listener.http = {
          protocol = "http";
          bind = [
            "[::1]:8087"
            "127.0.0.1:8087"
          ];
          tls.implicit = true;
        };
        listener.smtp = {
          protocol = "smtp";
          bind = [ "[::]:25" ];
        };
        listener.smtps = {
          protocol = "smtp";
          bind = [ "[::]:465" ];
          tls.implicit = true;
        };
        listener.imap = {
          protocol = "imap";
          bind = [ "[::]:993" ];
          tls.implicit = true;
        };
        listener.sieve = {
          protocol = "managesieve";
          bind = [ "[::]:4190" ];
          tls.implicit = true;
        };
      };
      email.folders = {
        archive = {
          name = "Archive";
          create = true;
          subscribe = true;
        };
      };
      report.analysis = {
        addresses = [
          "abuse@*"
          "dmarc@*"
          "noreply-dmarc-support@*"
          "noreply-smtp-tls-reporting@*"
          "postmaster@*"
        ];
        forward = true;
        store = "30d";
      };
      resolver = {
        type = "quad9";
        concurrency = 2;
        timeout = "5s";
        attempts = 2;
        preserve-intermediates = true;
        try-tcp-on-error = true;
        edns = true;
      };
      queue.limiter.inbound = {
        sender.enable = false;
        ip.enable = false;
      };
    };
  };

  services.caddy.virtualHosts = {
    "https://${domain}, https://autodiscover.${baseDomain}, https://autoconfig.${baseDomain}, https://mta-sts.${baseDomain}" =
      {
        extraConfig = ''
          tls ${tlsCert} ${tlsKey}
          reverse_proxy https://${domain}:8087
          respond /webmail* "Roundcube is now located at https://webmail.mainlining.org" 404
        '';
      };
    "https://${baseDomain}" = {
      extraConfig = "reverse_proxy /.well-known/jmap https://${domain}:8087";
    };
  };
}
