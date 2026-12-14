{ ... }:
# Foot terminal — enables the `foot --server` daemon so Hyprland's
# SUPER+RETURN can attach via `footclient`.
{
  programs.foot = {
    enable = true;
    server.enable = true;
  };
}