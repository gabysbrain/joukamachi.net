{
  pkgs,
  lib,
  config,
  ...
}:

{
  imports = [
    ../pkgs/kitchenowl.nix
  ];

  age.secrets.kitchenowl-secrets = {
    file = ../secrets/kitchenowl-secrets.age;
    owner = "kitchenowl";
    group = "1000";
    mode = "0440";
  };
  age.secrets.pg-kitchenowl-pw = {
    file = ../secrets/pg-kitchenowl-pw.age;
    owner = "kitchenowl";
    group = "1000";
    mode = "0440";
  };
  services.kitchenowl = {
    enable = true;

    port = 8912;
    frontendUrl = "https://shopping.joukamachi.net/";
    dataDir = "/var/lib/kitchenowl";

    dbHostname = "db.joukamachi.net";
    dbUsername = "kitchenowl";
    dbPasswordFile = config.age.secrets.pg-kitchenowl-pw.path;

    oauth = {
      issuer = "https://auth.joukamachi.net";
      clientId = "kitchenowl";
    };

    environmentFile = "${config.age.secrets.kitchenowl-secrets.path}";
  };

  services.caddy = {
    virtualHosts."shopping.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:8912
    '';
  };

}
