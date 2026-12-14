# Build LibreWolf/Firefox extensions from the flake inputs a.k.a. `ffExtensions`
# (the `ffext-*` entries in flake.nix). Each input downloads the .xpi straight
# from AMO, so the flake lock handles the hashes — no manual `sha256-*` strings.
{
  pkgs,
  lib,
  ffExtensions,
  ...
}:

let
  # Installs the already-fetched .xpi into Firefox's extension dir.
  mkExtension = id: src: pkgs.stdenv.mkDerivation {
    name = "firefox-extension-${id}";
    inherit src;
    preferLocalBuild = true;
    buildCommand = ''
      dst="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
      mkdir -p "$dst"
      install -v -m644 "$src" "$dst/${id}.xpi"
    '';
    passthru.addonId = id;
    meta.mozPermissions = [ "internal:privateBrowsingAllowed" ];
  };
in
# Same attr shape the old module produced: id -> { package; settings }.
lib.mapAttrs (id: src: {
  package = mkExtension id src;
  settings = { permissions = [ "internal:privateBrowsingAllowed" ]; };
}) ffExtensions