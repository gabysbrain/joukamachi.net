{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.services.kitchenowl;
  kitchenowlVersion = "v0.9.1";
  kitchenowlDigest = "sha256:e7526a4df44c779dfd70da6e46d9ec77b2d934fbafd1e7ebbcab75e4d49d8ac1";

  kitchenowlImage = pkgs.dockerTools.pullImage {
    imageName = "tombursch/kitchenowl";
    imageDigest = kitchenowlDigest;
    finalImageName = "kitchenowl";
    finalImageTag = kitchenowlVersion;
    hash = "sha256-d7qE6kMPkLQqSC9XA30aGRGfvMJsTanzU3CLdZNY9Bc=";
    #hash = "sha256-tJ5d5CvIAkc8caWg4qef6h2joCRqnKeD5fJHx/oKUYc=";
  };
in

with lib;

{
  options = {
    services.kitchenowl = {
      enable = mkOption {
        default = false;
        type = with types; bool;
        description = ''
          Start kitchenowl
        '';
      };

      port = mkOption {
        type = types.port;
        default = 8080;
        description = ''
          Port the listener should listen on
        '';
      };

      dataDir = mkOption {
        type = types.path;
        default = /var/lib/kitchenowl;
        description = ''
          path to kitchenowl data dir
        '';
      };

      dbHostname = mkOption {
        type = types.str;
        default = "localhost";
        description = ''
          hostname of the database server
        '';
      };

      dbPort = mkOption {
        type = types.int;
        default = 5432;
        description = ''
          port for the database server
        '';
      };

      dbUsername = mkOption {
        type = types.str;
        default = "kitchenowl";
        description = ''
          username for the database connection
        '';
      };

      dbPasswordFile = mkOption {
        type = types.str;
        description = ''
          location of the file with password for the database user
        '';
      };

      dbDatabase = mkOption {
        type = types.str;
        default = "kitchenowl";
        description = ''
          name of the database
        '';
      };

      frontendUrl = mkOption {
        type = types.str;
        description = ''
          proper url for the frontend. needed for oidc and such
        '';
      };

      environmentFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = ''
          environment variables too secret to pass normally (shhhh)
        '';
      };

      oauth = mkOption {
        type = types.submodule {
          options = {
            issuer = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = ''
                hostname of oidc provider
              '';
            };

            clientId = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = ''
                unique client id (secret is OIDC_CLIENT_SECRET in env file)
              '';
            };
          };
        };
      };
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      "kitchenowl" = {
        image = "kitchenowl:${kitchenowlVersion}";
        imageFile = kitchenowlImage;

        podman.user = "kitchenowl";
        user = "kitchenowl";
        extraOptions = [ "--userns=keep-id" ];

        ports = [ "${toString cfg.port}:8080" ];
        volumes = [
          "${cfg.dataDir}:/data"
          "/run/agenix:/run/agenix"
        ];
        environment = {
          JWT_SECRET_KEY = "changeme";
          FRONT_URL = cfg.frontendUrl;
          DB_DRIVER = "postgresql";
          DB_HOST = cfg.dbHostname;
          DB_NAME = cfg.dbDatabase;
          DB_USER = cfg.dbUsername;
          DB_PASSWORD_FILE = cfg.dbPasswordFile;
          DB_PORT = toString cfg.dbPort;
        }
        // lib.optionalAttrs (cfg.oauth.issuer != null) {
          OIDC_ISSUER = cfg.oauth.issuer;
          OIDC_CLIENT_ID = cfg.oauth.clientId;
        };

        environmentFiles = lib.optional (cfg.environmentFile != null) cfg.environmentFile;

        autoStart = true;
      };
    };

    users.users.kitchenowl = {
      isSystemUser = true;
      group = "kitchenowl";
      autoSubUidGidRange = true;
      createHome = true;
      home = cfg.dataDir;
      linger = true;
    };

    users.groups.kitchenowl = {};

    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0750 kitchenowl kitchenowl -"
    ];
  };
}
