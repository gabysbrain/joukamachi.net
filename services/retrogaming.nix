{
  config,
  pkgs,
  ...
}:

{
  users.users.gamer = {
    isNormalUser = true;
    home = "/home/gamer";
  };

  environment.systemPackages = with pkgs; [
    pegasus-frontend
    retroarch-free
    /*
      (retroarch.withCores (cores: with cores; [
        fbneo           # arcade
        mame2003-plus   # arcade
        dosbox-pure     # DOS
        beetle-pce      # Turbografix/NEC things
        gambatte        # GB/GBC
        mgba            # GBA
        melonds         # DS
        fceumm          # NES
        mupen64plus     # N64
        snes9x          # SNES
        genesis-plus-gx # genesis and mastersystem(?)
        picodrive       # sega 32x
        flycast         # Dreamcast
        duckstation     # PS
        dolphin         # Gamecube/Wii
        xemu            # Xbox
      ]))
    */
  ];

  services.xserver.enable = true;
  services.displayManager.autoLogin = {
    enable = true;
    user = "gamer";
  };
  services.greetd = {
    # copied off gamescope wiki page https://wiki.nixos.org/wiki/Steam
    enable = true;
    settings = {
      default_session = {
        command = "<start pegasus>";
        user = "gamer";
      };
    };
  };
}
