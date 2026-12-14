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

    # r2modman builds against electron_44 (which still provides the Buffer
    # global in sandboxed preloads; newer Electron dropped it, breaking
    # r2modman's download cache). Upstream now pins electron_44 itself, so no
    # override is needed.
    r2modman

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