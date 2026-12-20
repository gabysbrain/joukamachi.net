{
  config,
  ...
}:

{
  services.telegraf = {
    enable = true;
    extraConfig = {
      agent = {
        metric_batch_size = 100;
      };
      inputs = {
        # these should be set up for every system
        system = { };
        cpu = { };
        mem = { };
        systemd_units = { };
        swap = { };
        kernel = { };
        processes = { };
        net = { };
        netstat = { };
        interrupts = { };
        linux_sysctl_fs = { };
        disk = {
          ignore_fs = [
            "tmpfs"
            "devtmpfs"
          ];
        };
        diskio = { };
        temp = { };
      };
      outputs = {
        influxdb = {
          urls = [ "https://metrics.joukamachi.net" ];
          database = "victoriametrics";
          exclude_retention_policy_tag = true;
          content_encoding = "gzip";
        };
      };
    };
  };

  # for systemd/journald logs
  services.fluent-bit = {
    enable = true;

    settings = {
      pipeline = {
        inputs = [
          {
            name = "systemd";
          }
        ];
        outputs = [
          {
            name = "loki";
            host = "db.joukamachi.net";
            port = 3100;
          }
          {
            name = "http";
            host = "logs.joukamachi.net";
            port = 9428;
            uri = "/insert/jsonline?_stream_fields=_SYSTEMD_UNIT&_msg_field=MESSAGE&_time_field=date";
            format = "json_lines";
            json_date_format = "iso8601";
          }
        ];
      };
    };
  };
}
