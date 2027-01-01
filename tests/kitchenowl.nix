{ pkgs }:

pkgs.testers.runNixOSTest {
  name = "kitchenowl";

  nodes = {
    db = { ... }: {
      networking.firewall.allowedTCPPorts = [ 5432 ];

      services.postgresql = {
        enable = true;
        ensureUsers = [
          {
            name = "kitchenowl";
            ensureDBOwnership = true;
          }
        ];
        ensureDatabases = [ "kitchenowl" ];
        enableTCPIP = true;
        # port = 5432;
        authentication = pkgs.lib.mkOverride 10 ''
          #type database DBuser origin-address auth-method
          local all      all     trust
          # ... other auth rules ...

          # ipv4
          host  all      all     all   trust
          # ipv6
          host  all      all     ::1/128        trust
        '';

      };
    };
    machine = { ... }: {
      virtualisation = {
        diskSize = 4096; # 4 GiB (adjust higher if pulling larger images)
        memorySize = 2048; # 2 GiB RAM (your container peaked at ~750 MB)
      };

      imports = [ ../pkgs/kitchenowl.nix ];

      networking.firewall.allowedTCPPorts = [ 12345 ];
      services.kitchenowl = {
        enable = true;

        port = 12345;
        frontendUrl = "http://machine:12345/";
        dataDir = "/tmp/kitchenowl";
        dbHostname = "db";
        dbUsername = "kitchenowl";
        dbPasswordFile = "/run/agenix/pgpass";
      };
    };
  };

  testScript = ''

    start_all()

    machine.succeed("mkdir -p /tmp/kitchenowl")
    machine.succeed("mkdir -p /run/agenix")
    machine.succeed("echo sup > /run/agenix/pgpass")

    db.wait_for_unit("postgresql.service")
    machine.wait_for_unit("podman-kitchenowl.service")
    machine.wait_for_open_port(12345, timeout=90)
    machine.succeed("curl --fail http://machine:12345/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")
  '';
}
