{
  config,
  pkgs,
  ...
}:

{
  imports = [
    ../pkgs/restic-exporter-service.nix
  ];

  services.restic.server = {
    enable = true;
    dataDir = "/backup";
    listenAddress = "127.0.0.1:8000";

    # FIXME: maybe we want auth?
    extraFlags = [
      "--no-auth"
    ];

    prometheus = true;
  };

  # push to s3
  # HACK: get these out of /etc/ and just the store
  #environment.etc."rclone-offsite/filters.conf" = {
  #user = "restic";
  #group = "restic";
  #text = rclone-filters;
  #};
  # rclone bisync needs an md5 hash of the filters
  #environment.etc."rclone-offsite/filters.conf.md5" = {
  #user = "restic";
  #group = "restic";
  #text = (builtins.hashString "md5" rclone-filters);
  #};
  age.secrets.rclone-config = {
    owner = "restic";
    group = "restic";
    file = ../secrets/rclone-backblaze.age;
  };
  systemd.services.restic-offsite = {
    serviceConfig = {
      Type = "oneshot";
      User = "restic";
      Group = "restic";
      # TODO: use bisync one day
      ExecStart = ''
        ${pkgs.rclone}/bin/rclone \
          -v --stats-log-level NOTICE \
          --config ${config.age.secrets.rclone-config.path} \
          sync /backup backblaze:backupmybackup
      '';
    };
  };
  systemd.timers.restic-offsite = {
    wantedBy = [ "timers.target" ];
    partOf = [ "restic-offsite.service" ];
    timerConfig = {
      OnCalendar = "4:05:00";
      Unit = "restic-offsite.service";
    };
  };

  # restic metrics
  age.secrets.restic = {
    file = ../secrets/restic.age;
    owner = "restic";
    group = "restic";
  };

  services.restic-exporter = {
    enable = true;
    repoUrl = config.services.restic.server.dataDir;
    repoPasswordFile = config.age.secrets.restic.path;

    refreshInterval = 3 * 60 * 60; # 3 hours
  };

  services.telegraf = {
    extraConfig = {
      inputs = {
        prometheus = {
          urls = [
            "http://localhost:${toString config.services.restic-exporter.port}"
          ];
        };
      };
    };
  };

  services.caddy = {
    virtualHosts."backup.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:8000
      request_body {
        max_size 32MB
      }
    '';
  };
}
