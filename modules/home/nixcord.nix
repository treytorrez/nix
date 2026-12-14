{ ... }:
# NixCord — Discord client (with embedded Vencord) via the nixcord flake.
{
  programs.nixcord = {
    enable = true;
    # Legcord is the client used here, so don't install the separate stock
    # Discord client. This also avoids the "vencord.enable and equicord.enable
    # are both disabled" warning for the (unused) discord module.
    discord.enable = false;
    legcord = {
      enable = true;
      # Vencord bundles userPlugins; Equicord is left disabled.
      vencord.enable = true;

      settings = {
        channel = "stable";
        tray = "dynamic";
        minimizeToTray = true;
        mods = [ "vencord" ];
        doneSetup = true;
      };
    };
  };
}