# from https://github.com/mirosval/unbound-blocklist/tree/main
{
  config,
  lib,
  pkgs,
  ...
}:

let
  domain = "joukamachi.net";
  hosts = rec {
    "router" = "10.0.0.1";
    "main-switch" = "10.0.0.2";
    "lr-switch" = "10.0.0.3";
    "printer" = "10.0.0.30";
    "kura" = "10.0.0.50";
    "apple" = "10.0.0.51";
    "pumpkin" = "10.0.0.52";
    "bananacreme" = "10.0.0.53";
    "peach" = "10.0.0.54";
    "cherry" = "10.0.0.55";
    "katana" = "10.0.0.90";

    "auth" = hosts.apple;
    "backup" = hosts.kura;
    "chat" = hosts.kura;
    "code" = hosts.kura;
    "db" = hosts.kura;
    "grocy" = hosts.kura;
    "ldap" = hosts.apple;
    "logs" = hosts.peach;
    "media" = hosts.kura;
    "metrics" = hosts.peach;
    "monitor" = hosts.peach;
    "photos" = hosts.kura;
    "shopping" = hosts.cherry;
    "snapserver" = hosts.kura;
    "syncthing" = hosts.kura;
    "taskserver" = hosts.kura;
    "ttw.music" = hosts.kura;
    "zigbee" = hosts.bananacreme;

    "redis" = hosts.pumpkin;

    "mqtt" = hosts.bananacreme;

    "ns" = hosts.apple;
    "ns1" = hosts.apple;
    "ns2" = hosts.pumpkin;
  };
  whitelistDomains = pkgs.writeText "whitelist-domains.txt" ''
    email-int.babycenter.com
    s.youtube.com
    s2.youtube.com
  '';
in
{
  networking.firewall.allowedUDPPorts = [ 53 ];
  networking.firewall.allowedTCPPorts = [
    53
    5380
  ];

  services.blocky = {
    enable = true;
    settings = {
      ports = {
        dns = 53;
        http = 5380;
      };
      log.level = "warn";
      upstreams.groups = {
        default = [
          "https://dns.google/dns-query"
          #"https://dns.google/resolve?"
          "8.8.8.8"
          "1.1.1.1"
        ];
      };
      bootstrapDns = {
        upstream = "https://dns.google/dns-query";
        #upstream = "https://dns.google/resolve?";
        ips = [
          "8.8.8.8"
          "8.8.4.4"
        ];
      };
      blocking = {
        loading.downloads.timeout = "1m";
        denylists = {
          ads = [ "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts" ];
        };
        allowlists = {
          ads = [ whitelistDomains ];
        };
        clientGroupsBlock = {
          "10.0.0.81" = [ ];
          default = [ "ads" ];
        };
      };
      customDNS = {
        mapping =
          lib.attrsets.mapAttrs' (hostname: ip: lib.attrsets.nameValuePair (hostname + "." + domain) ip) hosts
          // {
            "." = "10.0.0.51";
          };
      };
      # monitoring (only prometheus is available)
      prometheus = {
        enable = true;
        path = "/metrics";
      };
    };
  };

  # monitoring
  services.telegraf = {
    extraConfig = {
      inputs = {
        prometheus = {
          urls = [
            "http://ns.joukamachi.net:${toString config.services.blocky.settings.ports.http}"
          ];
        };
      };
    };
  };
}
