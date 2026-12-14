{ ... }:
# Mako — Wayland notification daemon (replaces the archived fnott.nix).
# Stylix themes colors & font automatically, so no manual styling here.
{
  services.mako = {
    enable = true;
    settings = {
      default-timeout = 5000;
      border-radius = 4;
      padding = "10";
      margin = "10";
      # Click focuses/triggers the app behind the notification; right/middle dismiss.
      on-button-left = "invoke-default-action";
      on-button-right = "dismiss";
      on-button-middle = "dismiss-all";
    };
  };
}