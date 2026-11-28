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
      plugins = [ "github.com/faekiva/digitalocean@v0.0.0-20260330223359-536454ff4206" ];
      #plugins = [ "github.com/caddy-dns/digitalocean@v0.0.0-20250606074528-04bde2867106" ];
      hash = "sha256-jNyzX4evb4jdEX4fXXaz7PLUuQ/wDTzeKul934zspE8=";
    };
  };

  networking.firewall.allowedTCPPorts = [
    80
    443
  ];

}
