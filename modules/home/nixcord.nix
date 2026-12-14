{ ... }:
# NixCord — Discord client (with embedded Vencord) via the nixcord flake.
{
  programs.nixcord = {
    enable = true;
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