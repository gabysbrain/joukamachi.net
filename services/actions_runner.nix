{ pkgs, config, ... }:
let
  defaultRunnerConfig = uuid: {
    enable = true;
    # Obtaining the path to the runner token file may differ
    # tokenFile should be in format TOKEN=<secret>, since it's EnvironmentFile for systemd
    secrets.server.connections.default.token_url = config.age.secrets.forgejo-runner-token.path;
    settings.runner.labels = [
      "ubuntu-latest:docker://node:16-bullseye"
      "ubuntu-22.04:docker://node:16-bullseye"
      "ubuntu-20.04:docker://node:16-bullseye"
      "ubuntu-18.04:docker://node:16-buster"
      ## optionally provide native execution on the host:
      "native:host"
      "nixos"
    ];
    settings.server.connections.default = {
      url = "https://code.joukamachi.net";
      uuid = uuid;
    };
    hostPackages = with pkgs; [
      bash
      coreutils
      curl
      gawk
      gitMinimal
      gnused
      gnumake
      nix
      nodejs
      openssh
      wget
    ];
  };
in
{
  # cross-compile arch64
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  age.secrets.forgejo-runner-token.file = ../secrets/forgejo-runner-token.age;

  # podman or docker needed for vistualized runner hosts
  virtualisation = {
    containers.enable = true;
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };
  };

  services.forgejo-runner = {
    instances.runner-1 = defaultRunnerConfig "d3091459-1e98-484e-9903-1d3caf3aa068";
    instances.runner-2 = defaultRunnerConfig "29bc8041-f6f4-468f-82a4-a72ba17a6ec5";
  };
}
