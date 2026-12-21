{
  config,
  pkgs,
  ...
}:

let
  networkGear = [
    "10.0.0.1"
    "10.0.0.2"
    "10.0.0.3"
  ];
in
{
  imports = [
    ../pkgs/restic-exporter-service.nix
  ];

  age.secrets.grafana-secret = {
    file = ../secrets/grafana-secret.age;
    owner = "grafana";
  };
  services.grafana = {
    enable = true;
    settings.server = {
      http_addr = "127.0.0.1";
      http_port = 2342;
      domain = "monitor.joukamachi.net";
      root_url = "https://monitor.joukamachi.net";
    };
    settings.security.secret_key = "$__file{${config.age.secrets.grafana-secret.path}}";
  };

  # metrics data storage
  services.victoriametrics = {
    enable = true;
  };
  services.victorialogs = {
    enable = true;
    extraOptions = [
      "-retentionPeriod=90d"
    ];
  };

  networking.firewall.allowedTCPPorts = [
    8086
    8428
    9428
  ];

  services.telegraf = {
    extraConfig = {
      inputs = {
        prometheus = {
          urls = [
            "http://localhost:${toString config.services.restic-exporter.port}"
          ];
        };

        snmp = {
          agents = networkGear;
          version = 2;
          community = "public";

          field = [
            {
              oid = "SNMPv2-MIB::sysName.0";
              name = "host";
              is_tag = true;
            }
            {
              oid = "DISMAN-EVENT-MIB::sysUpTimeInstance";
              name = "uptime";
            }
          ];
          table = [
            # IF-MIB::ifTable contains counters on input and output traffic as well as errors and discards.
            {
              oid = "IF-MIB::ifTable";
              name = "interface";
              inherit_tags = [ "host" ];
              field = [
                # Interface tag - used to identify interface in metrics database
                {
                  oid = "IF-MIB::ifDescr";
                  name = "ifDescr";
                  is_tag = true;
                }
              ];
            }

            # IF-MIB::ifXTable contains newer High Capacity (HC) counters that do not overflow as fast for a few of the ifTable counters
            {
              oid = "IF-MIB::ifXTable";
              name = "interface";
              inherit_tags = [ "host" ];
              field = [
                # Interface tag - used to identify interface in metrics database
                {
                  oid = "IF-MIB::ifDescr";
                  name = "ifDescr";
                  is_tag = true;
                }
              ];
            }

            # EtherLike-MIB::dot3StatsTable contains detailed ethernet-level information about what kind of errors have been logged on an interface (such as FCS error, frame too long, etc)
            {
              oid = "EtherLike-MIB::dot3StatsTable";
              name = "interface";
              inherit_tags = [ "host" ];
              field = [
                # Interface tag - used to identify interface in metrics database
                {
                  oid = "IF-MIB::ifDescr";
                  name = "ifDescr";
                  is_tag = true;
                }
              ];
            }
          ];
        };
      };
    };
  };
  # need the snmp stuff for snmp translating
  systemd.services.telegraf.path = [ pkgs.net-snmp ];

  services.caddy = {
    virtualHosts."metrics.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:8428
    '';
    virtualHosts."logs.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:9428
    '';
    virtualHosts."monitor.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:2342
    '';
  };

}
