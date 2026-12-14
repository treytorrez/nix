{
  pkgs,
  lib,
  hostname ? "",
  ...
}: {
  home.packages = with pkgs; [
    # acpi powers the battery segment; only meaningful on battery hosts.
    (lib.mkIf (hostname == "laptop") acpi)
    fzf
  ];

  programs.tmux = {
    enable = true;
    mouse = true;
    clock24 = true;
    baseIndex = 1;
    escapeTime = 0;

    plugins = with pkgs.tmuxPlugins; [ tmux-fzf ];

    extraConfig = ''
      # tmux-fzf: fuzzy search on ?, ordered with panes/clipboard/process.
      set-environment -g TMUX_FZF_LAUNCH_KEY "?"
      set-environment -g TMUX_FZF_ORDER "session|window|pane|keybinding|command|clipboard|process"
      set -g default-terminal "tmux-256color"
      set -as terminal-overrides ",*:Tc"

      set -g allow-passthrough on

      # zsh.nix groups each terminal into its own session (no mirroring).
      # When a terminal's client goes away, reap only its grouped main-* session
      # — never the shared "main" anchor (which is never attached to directly)
      # and never standalone/SSH sessions. Formats only expand in run-shell args
      # inside hooks, so the kill goes through a nested tmux client
      # (run-shell children inherit $TMUX).
      set-hook -g client-detached 'run-shell "case \"#{session_name}\" in main-*) tmux kill-session -t =#{session_name} ;; esac"'

      set -g status-interval 30
      set -g status-left-length 30
      set -g status-right-length 80

      set -g status-bg black
      set -g status-fg green

      set -g status-left "#[fg=black,bg=green] #S "

      ${if hostname == "laptop" then ''
        # Battery % + clock; the segment polls `acpi`.
        set -g status-right "#[fg=green]Bat: #(acpi -b 2>/dev/null | cut -d, -f2 | tr -d ' ') %H:%M"
      '' else ''
        # Generic hosts: plain clock, no acpi polling.
        set -g status-right "%H:%M"
      ''}

      set -g window-status-current-style fg=black,bg=green
      set -g window-status-style fg=green,bg=black
      set -g window-status-format ' #I #W '
      set -g window-status-current-format ' #I #W '

      set -g pane-border-style fg=brightblue
      set -g pane-active-border-style fg=green
    '';
  };
}