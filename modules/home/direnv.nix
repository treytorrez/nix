{ ... }: {
  # Direnv hooks are wired up by zsh.nix, which sources a pre-generated hook
  # (built with `direnv hook zsh`) for fast startup instead of re-generating
  # it at runtime. nix-direnv integrates direnv with the nix store.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true; # faster nix integration
  };
}