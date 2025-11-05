{ config, pkgs, ... }:

let
  domain = "webmail.${baseDomain}";
  baseDomain = config.networking.domain;

  tlsKey = "${config.security.acme.certs."${baseDomain}".directory}/key.pem";
  tlsCert = "${config.security.acme.certs."${baseDomain}".directory}/fullchain.pem";
in
{
  networking.hosts."::1" = [ domain ];
  networking.hosts."127.0.0.1" = [ domain ];

  services.caddy.virtualHosts."https://${domain}".extraConfig = ''
    tls ${tlsCert} ${tlsKey}
    reverse_proxy http://${domain}:8091
  '';

  systemd.tmpfiles.rules = [
    "d /var/lib/roundcube/enigma 0750 roundcube roundcube -"
  ];

  services.roundcube = {
    enable = true;
    hostName = domain;
    dicts = with pkgs.aspellDicts; [
      af
      am
      ar
      ast
      az
      be
      bg
      bn
      br
      ca
      cs
      csb
      cy
      da
      de
      de-alt
      el
      en
      en-computers
      en-science
      eo
      es
      et
      fa
      fi
      fo
      fr
      fy
      ga
      gd
      gl
      grc
      gu
      gv
      he
      hi
      hil
      hr
      hsb
      hu
      hus
      hy
      ia
      id
      is
      it
      kn
      ku
      ky
      la
      lt
      lv
      mg
      mi
      mk
      ml
      mn
      mr
      ms
      mt
      nb
      nl
      nn
      ny
      pl
      pt_BR
      pt_PT
      qu
      ro
      ru
      rw
      sc
      sk
      sl
      sr
      sv
      sw
      ta
      te
      tet
      tk
      tl
      tn
      tr
      uk
      uz
      vi
      wa
      yi
      zu
    ];
    extraConfig = ''
      $config['imap_host'] = [
        'ssl://mail.${baseDomain}:993' => 'Stalwart'
      ];
      $config['smtp_host'] = 'ssl://mail.${baseDomain}:465';
      $config['smtp_user'] = "%u";
      $config['smtp_pass'] = "%p";
      $config['managesieve_host'] = 'ssl://mail.${baseDomain}:4190';
      $config['enigma_passwordless'] = true;
      $config['enigma_pgp_agent'] = '${pkgs.gnupg}/bin/gpg-agent';
      $config['enigma_pgp_binary'] = '${pkgs.gnupg}/bin/gpg';
      $config['enigma_pgp_gpgconf'] = '${pkgs.gnupg}/bin/gpgconf';
      $config['enigma_pgp_homedir'] = '/var/lib/roundcube/enigma';
      $config['session_lifetime'] = 1440;
      $config['message_show_email'] = true;
    '';
    plugins = [
      "archive"
      "enigma"
      "managesieve"
      "newmail_notifier"
    ];
  };

  services.nginx.virtualHosts.${domain} = {
    forceSSL = false;
    enableACME = false;
    listen = [
      {
        addr = "127.0.0.1";
        port = 8091;
      }
    ];
  };
}
