{ pkgs, config, ... }:
let
  defaultRunnerConfig = name: uuid: {
    enable = true;
    # Obtaining the path to the runner token file may differ
    # tokenFile should be in format TOKEN=<secret>, since it's EnvironmentFile for systemd
    secrets.server.connections.default.token_url =
      config.age.secrets."forgejo-runner-token-${name}".path;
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

  age.secrets.forgejo-runner-token-kura-1.file = ../secrets/forgejo-runner-token-kura-1.age;
  age.secrets.forgejo-runner-token-kura-2.file = ../secrets/forgejo-runner-token-kura-2.age;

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
    instances.runner-1 = defaultRunnerConfig "kura-1" "4800238c-0f65-4371-9806-46ab0634ad7a";
    instances.runner-2 = defaultRunnerConfig "kura-2" "e5c6a1f1-f1ad-46a3-bd3d-8d63e9a9a555";
  };
}
