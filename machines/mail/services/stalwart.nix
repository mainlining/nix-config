{
  config,
  lib,
  pkgs,
  ...
}:

let
  baseDomain = config.networking.domain;
  domain = config.networking.fqdn;

  tlsKey = "${config.security.acme.certs."${baseDomain}".directory}/key.pem";
  tlsCert = "${config.security.acme.certs."${baseDomain}".directory}/fullchain.pem";
in
{
  sops.secrets = {
    "stalwart/dbpass".owner = "root";
  };

  networking = {
    firewall = {
      allowedTCPPorts = [
        25
        465
        993
        4190
      ];
    };
    hosts = {
      "127.0.0.1" = [ domain ];
      "::1" = [ domain ];
    };
  };

  security.acme.defaults.reloadServices = [ "stalwart.service" ];

  systemd.services = {
    stalwart = {
      serviceConfig.SupplementaryGroups = [ "acme" ];
      requires = [ "postgresql.target" ];
      after = [ "postgresql.target" ];
    };

    postgresql-setup = {
      serviceConfig.LoadCredential = [ "dbpass:${config.sops.secrets."stalwart/dbpass".path}" ];
      script = lib.mkAfter ''
        PASSWORD=$(cat "$CREDENTIALS_DIRECTORY"/dbpass)
        psql -tAc "ALTER USER \"stalwart-mail\" WITH PASSWORD '$PASSWORD';"
      '';
    };
  };

  services = {
    postgresql = {
      ensureDatabases = [ "stalwart-mail" ];
      ensureUsers = [
        {
          name = "stalwart-mail";
          ensureDBOwnership = true;
        }
      ];
    };

    stalwart = {
      enable = true;
      stateVersion = "25.05";
      package = pkgs.stalwart_0_15;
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
          "sieve.*"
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
          secret = "$6$1PjUIDBh4JBGMe.0$QAc5hZ70JxBgAJiskm2N5C0movW8UOL23SlGvvWoVlHOCqOqVUASDVH8kQj5rvhNvQ5ITCyA8rLmFGVGKGE/Q0";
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
          rcpt.script = "'no-bounce'";
        };
        store = {
          db.type = "postgresql";
          db.host = "localhost";
          db.database = "stalwart-mail";
          db.user = "stalwart-mail";
          db.password = "%{file:%{env:CREDENTIALS_DIRECTORY}%/dbpass}%";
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
              "if" = "starts_with(url_path, '/dav/file')";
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
        sieve.trusted.scripts.no-bounce = {
          name = "Disable bounce messages for mailing lists";
          contents = ''
            require "envelope";
            if anyof (
              envelope :localpart :is "to" "aarch64_be",
              envelope :localpart :is "to" "aarch64be",
              envelope :localpart :is "to" "admin",
              envelope :localpart :is "to" "admins",
              envelope :localpart :is "to" "linux",
              envelope :localpart :is "to" "test"
            ) {
              set "envelope.from" "";
            }
          '';
        };
      };
      credentials.dbpass = config.sops.secrets."stalwart/dbpass".path;
    };
  };

  services.caddy.virtualHosts = {
    "https://${domain}, https://autodiscover.${baseDomain}, https://autoconfig.${baseDomain}, https://mta-sts.${baseDomain}" =
      {
        extraConfig = ''
          tls ${tlsCert} ${tlsKey}
          @davfile path /dav/file /dav/file/*
          respond @davfile "File storage has been disabled" 403
          respond /webmail* "Roundcube is now located at https://webmail.mainlining.org" 404
          reverse_proxy https://${domain}:8087
        '';
      };
    "https://${baseDomain}" = {
      extraConfig = ''
        @davfile path /dav/file /dav/file/*
        respond @davfile "File storage has been disabled" 403
        reverse_proxy /dav/* https://${domain}:8087
        reverse_proxy /jmap/* https://${domain}:8087
        reverse_proxy /.well-known/caldav https://${domain}:8087
        reverse_proxy /.well-known/carddav https://${domain}:8087
        reverse_proxy /.well-known/jmap https://${domain}:8087
      '';
    };
  };
}
