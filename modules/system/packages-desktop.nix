# =============================================================================
# GUI / desktop applications. CLI tools live in packages-cli.nix.
# =============================================================================
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # --- TERMINAL / LAUNCHER ------------------------------------------------
    st
    wmenu

    # --- BROWSERS ------------------------------------------------------------
    brave

    # --- MEDIA ---------------------------------------------------------------
    mpv
    tonearm
    feh
    zoom-us
    pinta
    mupdf
    cmus

    # Electron 45 dropped the Buffer global from sandboxed preload scripts, but
    # r2modman's preload uses Buffer.from() when caching downloads, which makes
    # every download fail with "Buffer is not defined". Upstream pins Electron
    # 38; 44 still provides Buffer in sandboxed preloads.
    (r2modman.override { electron = electron_44; })

    # --- AUDIO (pulseaudio pulled in for `pactl`) ---------------------------
    pulseaudio
    pavucontrol
    easyeffects

    # --- SYSTEM UTILITIES ---------------------------------------------------
    webcamoid
    gvfs
    brightnessctl
    wlr-randr
    wl-clipboard
    wev
    evtest
    libnotify

    # --- PRODUCTIVITY --------------------------------------------------------
    libreoffice-qt
    electron-mail
    anki-bin
    hunspell
    hunspellDicts.en_US

    # --- COMMUNICATION -------------------------------------------------------
    slack

    # --- DESKTOP ENV / HYPRLAND TOOLING --------------------------------------
    wf-recorder
    proton-vpn
    proton-pass
    thunar
    hyprshot
    remmina
    bluetui
    playerctl
    hyprshade

    # --- GAMES / MISC --------------------------------------------------------
    prismlauncher
  ];
}