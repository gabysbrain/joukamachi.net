{
  pkgs,
  config,
  ...
}:

{
  age.secrets.digitalocean = {
    file = ../secrets/digitalocean.age;
    owner = config.services.caddy.user;
  };

  services.caddy = {
    enable = true;
    environmentFile = config.age.secrets.digitalocean.path;
    globalConfig = ''
      acme_dns digitalocean {env.DO_AUTH_TOKEN}
    '';

    package = pkgs.caddy.withPlugins {
      plugins = [ "github.com/caddy-dns/digitalocean@v0.0.0-20250606074528-04bde2867106" ];
      hash = "sha256-y+6m4qGH4LBcFTU+w8ktYR8OxL/BfRcmm675c31MGKg=";
    };
  };
}
