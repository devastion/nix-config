{
  system.locale = {
    os.time.timeZone = "Europe/Sofia";

    nixos.services.xserver.xkb = {
      layout = "us,bg";
      variant = ",phonetic";
    };
  };
}
