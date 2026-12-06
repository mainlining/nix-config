{
  lib,
  pkgs,
  config,
  inputs,
  ...
}:
let
  domain = config.networking.domain;
  fqdn = "mail.${domain}";
  tlsKey = "${config.security.acme.certs."${domain}".directory}/key.pem";
  tlsCert = "${config.security.acme.certs."${domain}".directory}/fullchain.pem";
in
{
  imports = [
    "${inputs.nix-config-ungeskriptet}/modules/stalwart.nix"
  ];

  sops.secrets = {
    "stalwart/recoverypass".owner = config.users.users.root.name;
    "stalwart/cloudflare-apikey".owner = config.users.users.root.name;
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
      "::1" = [ fqdn ];
      "127.0.0.1" = [ fqdn ];
    };
  };

  systemd.services = {
    stalwart = {
      requires = [ config.systemd.targets.postgresql.name ];
      after = [ config.systemd.targets.postgresql.name ];
      before = [ config.systemd.services.caddy.name ];
    };
  };

  services = {
    stalwart = {
      enable = true;
      credentials = {
        cloudflare-apikey = config.sops.secrets."stalwart/cloudflare-apikey".path;
        tlsCert = tlsCert;
        tlsKey = tlsKey;
      };
      recoveryMode = {
        port = 8082;
        user = "admin";
        passwordFile = config.sops.secrets."stalwart/recoverypass".path;
      };
      datastore = {
        "@type" = "PostgreSql";
        host = "/run/postgresql";
        database = "stalwart";
      };
      plan = {
        enableDefaultPlan = true;
        sequence = [
          {
            "@type" = "reconcile";
            object = "NetworkListener";
            matchOn = [
              "name"
            ];
            value = {
              smtp = {
                name = "smtp";
                bind = {
                  "[::]:25" = true;
                };
                protocol = "smtp";
                useTls = true;
              };
              smtps = {
                name = "smtps";
                bind = {
                  "[::]:465" = true;
                };
                protocol = "smtp";
                useTls = true;
                implicitTls = true;
              };
              imaps = {
                name = "imaps";
                bind = {
                  "[::]:993" = true;
                };
                protocol = "imap";
                useTls = true;
                implicitTls = true;
              };
              sieve = {
                name = "sieve";
                bind = {
                  "[::]:4190" = true;
                };
                protocol = "manageSieve";
                useTls = true;
                implicitTls = true;
              };
              https = {
                bind = {
                  "[::1]:8082" = true;
                };
                implicitTls = true;
                name = "https";
                protocol = "http";
                useTls = true;
              };
            };
          }
          {
            "@type" = "reconcile";
            object = "SieveSystemScript";
            matchOn = [
              "name"
            ];
            value = {
              script-1 = {
                description = "Disable bounce messages for mailing lists";
                isActive = true;
                name = "no-bounce";
                contents = ''
                  require ["envelope", "variables"];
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
          }
          {
            "@type" = "reconcile";
            object = "DnsServer";
            matchOn = [
              "description"
            ];
            value = {
              cloudflare = {
                "@type" = "Cloudflare";
                description = "Cloudflare";
                pollInterval = 15000;
                propagationDelay = null;
                propagationTimeout = 60000;
                secret = {
                  "@type" = "File";
                  filePath = "/run/credentials/stalwart.service/cloudflare-apikey";
                };
                timeout = 30000;
                ttl = 300000;
              };
            };
          }
          {
            "@type" = "reconcile";
            object = "Certificate";
            matchOn = [
              "certificate"
            ];
            value = {
              certificate-1 = {
                certificate = {
                  "@type" = "File";
                  filePath = "/run/credentials/stalwart.service/tlsCert";
                };
                privateKey = {
                  "@type" = "File";
                  filePath = "/run/credentials/stalwart.service/tlsKey";
                };
              };
            };
          }
          {
            "@type" = "upsert";
            object = "Role";
            matchOn = [
              "description"
            ];
            value = {
              role-1 = {
                description = "User";
                disabledPermissions = {
                  davFilePropFind = true;
                  davFilePropPatch = true;
                  davFileGet = true;
                  davFileMkCol = true;
                  davFileDelete = true;
                  davFilePut = true;
                  davFileCopy = true;
                  davFileMove = true;
                  davFileLock = true;
                  davFileAcl = true;
                  jmapFileNodeGet = true;
                  jmapFileNodeChanges = true;
                  jmapFileNodeQuery = true;
                  jmapFileNodeQueryChanges = true;
                  jmapFileNodeCreate = true;
                  jmapFileNodeUpdate = true;
                  jmapFileNodeDestroy = true;
                  jmapFileNodeCopy = true;
                };
                enabledPermissions = {
                  authenticate = true;
                  authenticateWithAlias = true;
                  emailSend = true;
                  emailReceive = true;
                  calendarAlarmsSend = true;
                  calendarSchedulingSend = true;
                  calendarSchedulingReceive = true;
                  jmapPushSubscriptionGet = true;
                  jmapPushSubscriptionCreate = true;
                  jmapPushSubscriptionUpdate = true;
                  jmapPushSubscriptionDestroy = true;
                  jmapMailboxGet = true;
                  jmapMailboxChanges = true;
                  jmapMailboxQuery = true;
                  jmapMailboxQueryChanges = true;
                  jmapMailboxCreate = true;
                  jmapMailboxUpdate = true;
                  jmapMailboxDestroy = true;
                  jmapThreadGet = true;
                  jmapThreadChanges = true;
                  jmapEmailGet = true;
                  jmapEmailChanges = true;
                  jmapEmailQuery = true;
                  jmapEmailQueryChanges = true;
                  jmapEmailCreate = true;
                  jmapEmailUpdate = true;
                  jmapEmailDestroy = true;
                  jmapEmailCopy = true;
                  jmapEmailImport = true;
                  jmapEmailParse = true;
                  jmapSearchSnippetGet = true;
                  jmapIdentityGet = true;
                  jmapIdentityChanges = true;
                  jmapIdentityCreate = true;
                  jmapIdentityUpdate = true;
                  jmapIdentityDestroy = true;
                  jmapEmailSubmissionGet = true;
                  jmapEmailSubmissionChanges = true;
                  jmapEmailSubmissionQuery = true;
                  jmapEmailSubmissionQueryChanges = true;
                  jmapEmailSubmissionCreate = true;
                  jmapEmailSubmissionUpdate = true;
                  jmapEmailSubmissionDestroy = true;
                  jmapVacationResponseGet = true;
                  jmapVacationResponseCreate = true;
                  jmapVacationResponseUpdate = true;
                  jmapVacationResponseDestroy = true;
                  jmapSieveScriptGet = true;
                  jmapSieveScriptQuery = true;
                  jmapSieveScriptValidate = true;
                  jmapSieveScriptCreate = true;
                  jmapSieveScriptUpdate = true;
                  jmapSieveScriptDestroy = true;
                  jmapPrincipalGet = true;
                  jmapPrincipalQuery = true;
                  jmapPrincipalChanges = true;
                  jmapPrincipalQueryChanges = true;
                  jmapPrincipalGetAvailability = true;
                  jmapQuotaGet = true;
                  jmapQuotaChanges = true;
                  jmapQuotaQuery = true;
                  jmapQuotaQueryChanges = true;
                  jmapBlobGet = true;
                  jmapBlobCopy = true;
                  jmapBlobLookup = true;
                  jmapBlobUpload = true;
                  jmapAddressBookGet = true;
                  jmapAddressBookChanges = true;
                  jmapAddressBookCreate = true;
                  jmapAddressBookUpdate = true;
                  jmapAddressBookDestroy = true;
                  jmapContactCardGet = true;
                  jmapContactCardChanges = true;
                  jmapContactCardQuery = true;
                  jmapContactCardQueryChanges = true;
                  jmapContactCardCreate = true;
                  jmapContactCardUpdate = true;
                  jmapContactCardDestroy = true;
                  jmapContactCardCopy = true;
                  jmapContactCardParse = true;
                  jmapShareNotificationGet = true;
                  jmapShareNotificationChanges = true;
                  jmapShareNotificationQuery = true;
                  jmapShareNotificationQueryChanges = true;
                  jmapShareNotificationCreate = true;
                  jmapShareNotificationUpdate = true;
                  jmapShareNotificationDestroy = true;
                  jmapCalendarGet = true;
                  jmapCalendarChanges = true;
                  jmapCalendarCreate = true;
                  jmapCalendarUpdate = true;
                  jmapCalendarDestroy = true;
                  jmapCalendarEventGet = true;
                  jmapCalendarEventChanges = true;
                  jmapCalendarEventQuery = true;
                  jmapCalendarEventQueryChanges = true;
                  jmapCalendarEventCreate = true;
                  jmapCalendarEventUpdate = true;
                  jmapCalendarEventDestroy = true;
                  jmapCalendarEventCopy = true;
                  jmapCalendarEventParse = true;
                  jmapCalendarEventNotificationGet = true;
                  jmapCalendarEventNotificationChanges = true;
                  jmapCalendarEventNotificationQuery = true;
                  jmapCalendarEventNotificationQueryChanges = true;
                  jmapCalendarEventNotificationCreate = true;
                  jmapCalendarEventNotificationUpdate = true;
                  jmapCalendarEventNotificationDestroy = true;
                  jmapParticipantIdentityGet = true;
                  jmapParticipantIdentityChanges = true;
                  jmapParticipantIdentityCreate = true;
                  jmapParticipantIdentityUpdate = true;
                  jmapParticipantIdentityDestroy = true;
                  jmapCoreEcho = true;
                  jmapMetadataGet = true;
                  jmapMetadataSet = true;
                  jmapMetadataPrivate = true;
                  imapAuthenticate = true;
                  imapAclGet = true;
                  imapAclSet = true;
                  imapMyRights = true;
                  imapListRights = true;
                  imapAppend = true;
                  imapCapability = true;
                  imapId = true;
                  imapCopy = true;
                  imapMove = true;
                  imapCreate = true;
                  imapDelete = true;
                  imapEnable = true;
                  imapExpunge = true;
                  imapFetch = true;
                  imapIdle = true;
                  imapList = true;
                  imapLsub = true;
                  imapNamespace = true;
                  imapRename = true;
                  imapSearch = true;
                  imapSort = true;
                  imapSelect = true;
                  imapExamine = true;
                  imapStatus = true;
                  imapStore = true;
                  imapSubscribe = true;
                  imapThread = true;
                  imapMetadataGet = true;
                  imapMetadataSet = true;
                  imapMetadataPrivate = true;
                  pop3Authenticate = true;
                  pop3List = true;
                  pop3Uidl = true;
                  pop3Stat = true;
                  pop3Retr = true;
                  pop3Dele = true;
                  sieveAuthenticate = true;
                  sieveListScripts = true;
                  sieveSetActive = true;
                  sieveGetScript = true;
                  sievePutScript = true;
                  sieveDeleteScript = true;
                  sieveRenameScript = true;
                  sieveCheckScript = true;
                  sieveHaveSpace = true;
                  davSyncCollection = true;
                  davExpandProperty = true;
                  davPrincipalAcl = true;
                  davPrincipalList = true;
                  davPrincipalMatch = true;
                  davPrincipalSearch = true;
                  davPrincipalSearchPropSet = true;
                  davCardPropFind = true;
                  davCardPropPatch = true;
                  davCardGet = true;
                  davCardMkCol = true;
                  davCardDelete = true;
                  davCardPut = true;
                  davCardCopy = true;
                  davCardMove = true;
                  davCardLock = true;
                  davCardAcl = true;
                  davCardQuery = true;
                  davCardMultiGet = true;
                  davCalPropFind = true;
                  davCalPropPatch = true;
                  davCalGet = true;
                  davCalMkCol = true;
                  davCalDelete = true;
                  davCalPut = true;
                  davCalCopy = true;
                  davCalMove = true;
                  davCalLock = true;
                  davCalAcl = true;
                  davCalQuery = true;
                  davCalMultiGet = true;
                  davCalFreeBusyQuery = true;
                  sysAccountPasswordGet = true;
                  sysAccountPasswordUpdate = true;
                  sysAccountSettingsGet = true;
                  sysAccountSettingsUpdate = true;
                  sysApiKeyGet = true;
                  sysApiKeyCreate = true;
                  sysApiKeyUpdate = true;
                  sysApiKeyDestroy = true;
                  sysApiKeyQuery = true;
                  sysAppPasswordGet = true;
                  sysAppPasswordCreate = true;
                  sysAppPasswordUpdate = true;
                  sysAppPasswordDestroy = true;
                  sysAppPasswordQuery = true;
                  sysMaskedEmailGet = true;
                  sysMaskedEmailCreate = true;
                  sysMaskedEmailUpdate = true;
                  sysMaskedEmailDestroy = true;
                  sysMaskedEmailQuery = true;
                  sysOAuthGrantGet = true;
                  sysOAuthGrantDestroy = true;
                  sysOAuthGrantQuery = true;
                  sysPublicKeyGet = true;
                  sysPublicKeyCreate = true;
                  sysPublicKeyUpdate = true;
                  sysPublicKeyDestroy = true;
                  sysPublicKeyQuery = true;
                  sysSpamTrainingSampleGet = true;
                  sysSpamTrainingSampleDestroy = true;
                  sysSpamTrainingSampleQuery = true;
                  sysPasskeyGet = true;
                  sysPasskeyCreate = true;
                  sysPasskeyUpdate = true;
                  sysPasskeyDestroy = true;
                  sysPasskeyQuery = true;
                  sysBlockedSenderGet = true;
                  sysBlockedSenderCreate = true;
                  sysBlockedSenderDestroy = true;
                  sysBlockedSenderQuery = true;
                  sysCalendarSettingsGet = true;
                  sysCalendarSettingsUpdate = true;
                  sysMailRuleGet = true;
                  sysMailRuleCreate = true;
                  sysMailRuleUpdate = true;
                  sysMailRuleDestroy = true;
                  sysMailRuleQuery = true;
                  sysSafeSenderGet = true;
                  sysSafeSenderCreate = true;
                  sysSafeSenderDestroy = true;
                  sysSafeSenderQuery = true;
                };
              };
              role-2 = {
                description = "Send Only";
                enabledPermissions = {
                  authenticate = true;
                  emailSend = true;
                };
              };
            };
          }
          {
            "@type" = "upsert";
            object = "Domain";
            matchOn = [
              "name"
            ];
            value = {
              domain-1 = {
                allowRelaying = false;
                catchAllAddress = null;
                certificateManagement = {
                  "@type" = "Manual";
                };
                description = domain;
                dkimManagement = {
                  "@type" = "Automatic";
                  algorithms = {
                    Dkim1Ed25519Sha256 = true;
                    Dkim1RsaSha256 = true;
                    Dkim2Ed25519Sha256 = true;
                    Dkim2MlDsa44 = true;
                    Dkim2RsaSha256 = true;
                  };
                  deleteAfter = 2592000000;
                  retireAfter = 604800000;
                  rotateAfter = 7776000000;
                  selectorTemplate = "v{version}-{algorithm}-{date-%Y%m%d}";
                };
                dnsManagement = {
                  "@type" = "Automatic";
                  allowSubdomainSigning = true;
                  dnsServerId = "#cloudflare";
                  origin = null;
                  publishRecords = {
                    autoConfig = true;
                    autoConfigLegacy = true;
                    autoDiscover = true;
                    caa = true;
                    dkim = true;
                    dmarc = true;
                    mtaSts = true;
                    mx = true;
                    spf = true;
                    srv = true;
                    tlsRpt = true;
                    tlsa = true;
                    dkim2Policy = true;
                  };
                };
                enable = true;
                name = domain;
                reportAddressUri = "mailto:postmaster";
                subAddressing = {
                  "@type" = "Enabled";
                };
              };
              domain-2 = {
                allowRelaying = false;
                catchAllAddress = null;
                certificateManagement = {
                  "@type" = "Manual";
                };
                description = "tauchgang.dev";
                dkimManagement = {
                  "@type" = "Manual";
                };
                dnsManagement = {
                  "@type" = "Manual";
                };
                enable = true;
                name = "tauchgang.dev";
                reportAddressUri = "mailto:postmaster";
                subAddressing = {
                  "@type" = "Enabled";
                };
              };
            };
          }
          {
            "@type" = "update";
            object = "SystemSettings";
            value = {
              defaultCertificateId = "#certificate-1";
              defaultDomainId = "#domain-1";
              defaultHostname = fqdn;
              includeSecrets = false;
              mailExchangers = {
                "0" = {
                  hostname = null;
                  priority = 10;
                };
              };
              services = {
                caldav = {
                  cleartext = false;
                  hostname = null;
                };
                carddav = {
                  cleartext = false;
                  hostname = null;
                };
                imap = {
                  cleartext = false;
                  hostname = null;
                };
                jmap = {
                  cleartext = false;
                  hostname = null;
                };
                managesieve = {
                  cleartext = false;
                  hostname = null;
                };
                smtp = {
                  cleartext = false;
                  hostname = null;
                };
              };
            };
          }
          {
            "@type" = "update";
            object = "MtaSts";
            value = {
              maxAge = 86400000;
              mode = "enforce";
              mxHosts = {
                "*.${domain}" = true;
                "${domain}" = true;
              };
            };
          }
          {
            "@type" = "update";
            object = "MtaStageConnect";
            value = {
              smtpGreeting = {
                "else" = "'Welcome to ' + system('hostname') + '! :3'";
              };
            };
          }
          {
            "@type" = "update";
            object = "MtaStageData";
            value = {
              maxMessages = {
                match = {
                  "0" = {
                    "if" = "!is_empty(authenticated_as)";
                    "then" = "100";
                  };
                };
                "else" = "10";
              };
            };
          }
          {
            "@type" = "update";
            object = "MtaStageRcpt";
            value = {
              script = {
                "else" = "'no-bounce'";
              };
            };
          }
          {
            "@type" = "update";
            object = "ReportSettings";
            value = {
              inboundReportAddresses = {
                "postmaster@*" = true;
                "abuse@*" = true;
                "dmarc@*" = true;
                "noreply-dmarc-support@*" = true;
                "noreply-smtp-tls-reporting@*" = true;
              };
            };
          }
          {
            "@type" = "update";
            object = "SenderAuth";
            value = {
              arcVerify = {
                "else" = "disable";
              };
              dkimStrict = true;
              dkimVerify = {
                "else" = "disable";
                match = {
                  "0" = {
                    "if" = "is_empty(authenticated_as)";
                    "then" = "strict";
                  };
                };
              };
              dmarcVerify = {
                "else" = "disable";
                match = {
                  "0" = {
                    "if" = "local_port == 25";
                    "then" = "strict";
                  };
                };
              };
              reverseIpVerify = {
                "else" = "disable";
                match = {
                  "0" = {
                    "if" = "local_port == 25";
                    "then" = "relaxed";
                  };
                };
              };
              spfEhloVerify = {
                "else" = "disable";
                match = {
                  "0" = {
                    "if" = "local_port == 25";
                    "then" = "relaxed";
                  };
                };
              };
              spfFromVerify = {
                "else" = "disable";
                match = {
                  "0" = {
                    "if" = "local_port == 25";
                    "then" = "relaxed";
                  };
                };
              };
            };
          }
          {
            "@type" = "update";
            object = "Http";
            value = {
              clientIpSource = "xForwardedFor";
              enableHsts = false;
              forwardedHops = 1;
              usePermissiveCors = true;
            };
          }
          {
            "@type" = "update";
            object = "SpamPyzor";
            value = {
              enable = true;
            };
          }
        ];
      };
    };
    postgresql = {
      ensureDatabases = [ "stalwart" ];
      ensureUsers = [
        {
          name = "stalwart";
          ensureDBOwnership = true;
        }
      ];
    };
    caddy.virtualHosts =
      let
        caddyEntry = lib.concatMapStringsSep ", " (x: "https://${x}") [
          "${fqdn}"
          "autoconfig.${domain}"
          "autodiscover.${domain}"
          "mta-sts.${domain}"
          "ua-auto-config.${domain}"
        ];
      in
      {
        "https://${fqdn}, https://autoconfig.${domain}, https://autodiscover.${domain}, https://mta-sts.${domain}, https://ua-auto-config.${domain}".extraConfig =
          ''
            tls ${tlsCert} ${tlsKey}
            respond /webmail* "Roundcube is now located at https://webmail.mainlining.org" 404
            @local {
              path *
              remote_ip ::1 127.0.0.0/8
            }
            reverse_proxy @local https://${fqdn}:8082 {
              header_up -X-Forwarded-*
            }
            reverse_proxy https://${fqdn}:8082
          '';
      };
  };
}
