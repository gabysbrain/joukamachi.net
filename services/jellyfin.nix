{
  pkgs,
  ...
}:

{
  services.jellyfin.enable = true;

  # hardware transcoding
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      libva-vdpau-driver
      libvdpau-va-gl

      rocmPackages.clr
    ];
  };

  services.caddy = {
    virtualHosts."media.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:8096
    '';
  };
}
