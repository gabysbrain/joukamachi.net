{
  pkgs,
  ...
}:

{
  imports = [
    ./includes/rpi3.nix
    ./includes/server.nix
    ./includes/deploy.nix
    ./includes/monitoring.nix

    # services to put here
    ./services/monitoring.nix
  ];

  networking.hostName = "peach";

  fileSystems."/data" = {
    device = "/dev/disk/by-label/data";
    fsType = "ext4";
  };
  fileSystems."/var/lib/private/victoriametrics" = {
    device = "/data/victoriametrics";
    options = [ "bind" ];
    fsType = "none";
  };
  fileSystems."/var/lib/private/victorialogs" = {
    device = "/data/victorialogs";
    options = [ "bind" ];
    fsType = "none";
  };

  # Packages
  environment.systemPackages = with pkgs; [
    # customize as needed!
  ];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.05";
}
