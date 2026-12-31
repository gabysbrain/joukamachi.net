{
  pkgs,
  config,
  ...
}:

{
  age.secrets.pg-kitchenowl-pw = {
    file = ../secrets/pg-kitchenowl-pw.age;
    owner = "postgres";
    group = "postgres";
  };
  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_16;
    enableTCPIP = true;
    dataDir = "/db/postgres";
    authentication = pkgs.lib.mkOverride 10 ''
      local all all trust
      host  sameuser all 127.0.0.1/32 scram-sha-256
      host  sameuser all 10.0.0.0/24 scram-sha-256
    '';

    # TODO: ideally in auth.nix but that's on another host
    ensureDatabases = [ "authelia" "kitchenowl" ];
    ensureUsers = [
      {
        name = "authelia";
        ensureDBOwnership = true;
        ensureClauses = {
          login = true;
        };
      }
      {
        name = "kitchenowl";
        ensureDBOwnership = true;
      }
    ];
  };

  # set user passwords here
  systemd.services.postgresql-setup.postStart = ''
    password=$(cat "${config.age.secrets.pg-kitchenowl-pw.path}")
    ${config.services.postgresql.package}/bin/psql -tA -c "ALTER ROLE kitchenowl WITH PASSWORD '$(cat "${config.age.secrets.pg-kitchenowl-pw.path}")';"
  '';


  networking.firewall.allowedTCPPorts = [ 5432 ];

  services.postgresqlBackup = {
    enable = true;
    backupAll = true;
    location = "/db/dumps/pg";
  };

}
