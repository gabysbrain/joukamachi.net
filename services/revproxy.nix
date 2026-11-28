{
  config,
  ...
}:

{
  networking.firewall.allowedTCPPorts = [
    80
    443
  ];

  # virtual host to backup url
  services.nginx = {
    enable = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    clientMaxBodySize = "10g";

    virtualHosts."cachix.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:18080/";
      };
      extraConfig = ''
        client_max_body_size 1024M;
      '';
    };

  };

  age.secrets.digitalocean.file = ../secrets/digitalocean.age;
  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "torsneyt@gmail.com";
      dnsProvider = "digitalocean";
      environmentFile = config.age.secrets.digitalocean.path;
    };
  };

}
