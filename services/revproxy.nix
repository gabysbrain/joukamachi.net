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

    virtualHosts."media.joukamachi.net" = {
      forceSSL = true;
      enableACME = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:8096";
      };

      locations."/socket" = {
        proxyPass = "http://localhost:8096";
        # needed for websockets
        #proxy_set_header Upgrade ''$http_upgrade;
        #proxy_set_header Connection "upgrade";
        #proxy_set_header Host $host;
        #proxy_set_header X-Real-IP ''$remote_addr;
        #proxy_set_header X-Forwarded-For ''$proxy_add_x_forwarded_for;
        #proxy_set_header X-Forwarded-Proto ''$scheme;
        #proxy_set_header X-Forwarded-Protocol ''$scheme;
        #proxy_set_header X-Forwarded-Host ''$http_host;
        extraConfig = ''
          proxy_set_header Upgrade ''$http_upgrade;
          proxy_set_header Connection ''$http_connection;
        '';
      };
    };

    virtualHosts."backup.joukamachi.net" = {
      forceSSL = true;
      enableACME = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:8000";
      };
      extraConfig = ''
        client_max_body_size 32M;
      '';
    };

    virtualHosts."metrics.joukamachi.net" = {
      forceSSL = true;
      enableACME = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://peach.joukamachi.net:8428";
        # needed for websockets
        extraConfig = ''
          proxy_set_header Upgrade ''$http_upgrade;
          proxy_set_header Connection ''$http_connection;
        '';
      };
    };

    virtualHosts."monitor.joukamachi.net" = {
      forceSSL = true;
      enableACME = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://peach.joukamachi.net:2342";
        # needed for websockets
        extraConfig = ''
          proxy_set_header Upgrade ''$http_upgrade;
          proxy_set_header Connection ''$http_connection;
        '';
      };
    };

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

    virtualHosts."auth.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://apple.joukamachi.net:9091";
      };
    };

    virtualHosts."chat.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:${toString config.services.matrix-tuwunel.settings.global.port}/";
      };
      extraConfig = ''
        client_max_body_size ${toString config.services.matrix-tuwunel.settings.global.max_request_size};
      '';
    };

    virtualHosts."code.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:3001/";
      };
    };

    virtualHosts."ldap.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://apple.joukamachi.net:17170";
      };
    };

    virtualHosts."photos.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://[::1]:${toString config.services.immich.port}";
        proxyWebsockets = true;
      };
    };

    virtualHosts."snapserver.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:1780/";
        # needed for websockets
        extraConfig = ''
          proxy_set_header Upgrade ''$http_upgrade;
          proxy_set_header Connection ''$http_connection;
        '';
      };
    };

    virtualHosts."syncthing.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://${config.services.syncthing.guiAddress}";
        proxyWebsockets = true;
        recommendedProxySettings = false;
        extraConfig = ''
          proxy_set_header Host "127.0.0.1:8384";
        '';
      };
    };

    virtualHosts."ttw.music.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://localhost:6680/";
        # needed for websockets
        extraConfig = ''
          proxy_set_header Upgrade ''$http_upgrade;
          proxy_set_header Connection ''$http_connection;
        '';
      };
    };

    virtualHosts."zigbee.joukamachi.net" = {
      enableACME = true;
      forceSSL = true;
      acmeRoot = null;
      locations."/" = {
        proxyPass = "http://bananacreme.joukamachi.net:8080/";
        # needed for websockets
        extraConfig = ''
          proxy_set_header Upgrade ''$http_upgrade;
          proxy_set_header Connection ''$http_connection;
        '';
      };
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
