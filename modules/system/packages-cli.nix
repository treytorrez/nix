# =============================================================================
# CLI / development tools (system-wide). GUI apps live in packages-desktop.nix;
# packages owned by Home Manager (zsh, git, tmux, fzf, starship, direnv, neovim,
# emacs, zed-editor, kitty, foot, nyxt, pi-coding-agent, lazygit) are excluded.
# =============================================================================
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # --- SHELLS / SHELL UTILITIES -----------------------------------------
    plocate
    bash
    delta
    aria2
    curl
    wget
    ripgrep
    ripgrep-all
    bat
    sops
    pciutils
    yazi
    btop
    gnumake
    zip
    unzip
    (import ../../packages/new-nix-shell.nix { inherit pkgs; })
    (import ../../packages/git-autocommit.nix { inherit pkgs; })
    gh
    figlet
    pandoc
    p7zip
    neomutt
    mutt-wizard
    gettext
    isync
    pass
    browsh
    w3m
    croc
    exiftool
    mdr # markdown render

    # --- EDITORS -----------------------------------------------------------
    nano

    # --- DEVELOPMENT --------------------------------------------------------
    uv
    opencode
    nixfmt
    android-tools
    gcc

    # --- CREDENTIALS ---------------------------------------------------------
    gnupg
    pinentry-all

    # --- LLM -----------------------------------------------------------------
    tmuxai
    (llm.withPlugins {
      llm-openrouter = true;
      llm-cmd = true;
      llm-ls = true;
      llm-docs = true;
      llm-git = true;
    })

    # --- FUN -----------------------------------------------------------------
    cbonsai
    asciiquarium
    cowsay
    fortune
    toilet
  ];
}