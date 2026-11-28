{
  config,
  ...
}:

{
  age.secrets.syncthing-gui-pw.file = ../secrets/syncthing-gui-pw.age;
  services.syncthing = {
    enable = true;
    openDefaultPorts = true;

    settings.gui = {
      user = "tom";
    };
    guiPasswordFile = config.age.secrets.syncthing-gui-pw.path;

    overrideDevices = false;
    overrideFolders = false;
  };

  services.caddy = {
    virtualHosts."syncthing.joukamachi.net".extraConfig = ''
      reverse_proxy http://${config.services.syncthing.guiAddress} {
        header_up Host {upstream_hostport}
      }
    '';
  };
}
