{
  config,
  lib,
  pkgs,
  ...
}:
# -----------------------------------------------------------------------------
# zsh: fast startup via pregenerated hooks + deferred plugin loading, vi-mode
# bindings, and auto-attach to a shared tmux session.
# -----------------------------------------------------------------------------
let
  # --- Prebuilt hooks: render full init at build time (validated in zsh -n) so
  # --- the shell config stays tiny and startup avoids running the generators.
  starshipInit = pkgs.runCommand "starship-init.zsh" { } ''
    ${pkgs.starship}/bin/starship init zsh --print-full-init > "$out"
    ${pkgs.zsh}/bin/zsh -n "$out"
  '';
  direnvInit = pkgs.runCommand "direnv-init.zsh" { } ''
    ${pkgs.direnv}/bin/direnv hook zsh > "$out"
    ${pkgs.zsh}/bin/zsh -n "$out"
  '';
in
{
  # --- Prebuilt hooks: disable the modules' own runtime integration; we source
  # --- the generated init ourselves (above) to control ordering.
  programs.starship.enableZshIntegration = lib.mkForce false;
  programs.direnv.enableZshIntegration = lib.mkForce false;

  programs.zsh = {
    enable = true;
    enableCompletion = true;

    # --- Completion: compinit re-keyed per home update, regenerated at most
    # --- every 24h, and deferred so the first prompt paints before it runs.
    completionInit = ''
      : ''${ZSH_COMPDUMP:="''${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compdump-${builtins.unsafeDiscardStringContext (builtins.baseNameOf config.home.path)}-$ZSH_VERSION"}
      autoload -Uz compinit calendar calendar_add
      _init_completion() {
        local -A st
        zmodload -F zsh/stat b:zstat
        if [[ -s "$ZSH_COMPDUMP" ]] && zstat -H st "$ZSH_COMPDUMP" && (( st[mtime] + 86400 > EPOCHSECONDS )); then
          compinit -C -d "$ZSH_COMPDUMP"
        else
          mkdir -p "''${ZSH_COMPDUMP:h}"
          compinit -i -d "$ZSH_COMPDUMP"
          [[ ! -f "$ZSH_COMPDUMP" ]] || touch "$ZSH_COMPDUMP"
        fi
        [[ ! -s "$ZSH_COMPDUMP" || "$ZSH_COMPDUMP.zwc" -nt "$ZSH_COMPDUMP" ]] || zcompile "$ZSH_COMPDUMP"
      }
      zsh-defer -a _init_completion
    '';

    # --- Aliases ---
    shellAliases = {
      ls = "ls -FGAh --color=tty";
      ll = "ls --color=tty -l";
      psgrep = "ps aux | rg";
      nvimprovements = "nvim $HOME/Documents/personal/improvements.md";
      recomp = ''rm -f -- "$ZSH_COMPDUMP" "$ZSH_COMPDUMP.zwc" && _init_completion'';
      xo = "xdg-open";
      gs = "git status";
      ga = "git add";
    };

    # --- Session vars ---
    sessionVariables = {
      MANPAGER = "bat -l man --strip-ansi always --style='-numbers'";
      EDITOR = "nvim";
    };

    # --- Startup / Functions / Deferred plugins & prompt (ordered by mkOrder) ---
    initContent = lib.mkMerge [
      (lib.mkOrder 500 ''
        # --- Startup: auto-attach this terminal to the shared tmux session.
        # Grouped per-TTY main-XXX sessions share "main"'s window list while
        # keeping independent viewports (active window is per-session), so
        # terminals don't mirror each other and windows outlive them.
        if [[ -o interactive && -z "$TMUX" && -z "$SSH_CONNECTION" && -z "$NO_TMUX" && -t 0 && -t 1 && "$TERM" != dumb ]]; then
          # Deliberately NOT exec: `Prefix + d` must detach back to this plain
          # zsh prompt in the same Foot window, not close it.
          # SSH_CONNECTION skips auto-attach so SSH sessions don't nest tmux;
          # use local tmux tabs to reach SSH hosts instead.
          # NO_TMUX is set by the SUPER+SHIFT+RETURN Foot shortcut, which opens
          # a plain Foot shell with no tmux.
          ${pkgs.tmux}/bin/tmux has-session -t '=main' 2>/dev/null ||
            ${pkgs.tmux}/bin/tmux new-session -d -s main 2>/dev/null
          ${pkgs.tmux}/bin/tmux new-session -A -s "main-''${TTY##*/}" -t '=main' \; new-window
        fi
        source ${pkgs.zsh-defer}/share/zsh-defer/zsh-defer.plugin.zsh
        zmodload zsh/datetime # EPOCHSECONDS + deja's EPOCHREALTIME

        # --- vi-mode: viins/vicmd keymaps + cursor shape (DECSCUSR).
        bindkey -v
        KEYTIMEOUT=1
        # Cursor shape is the mode indicator: beam in insert, block in
        # normal/visual (tmux >= 3.2 forwards it). zle init doesn't fire
        # keymap-select, so precmd pins the beam for each new prompt.
        zle-keymap-select() {
          case $KEYMAP in
            (main|viins) print -n -- '\e[6 q' ;;
            (*) print -n -- '\e[2 q' ;;
          esac
        }
        zle -N zle-keymap-select
        _vi_prompt_beam() print -n -- '\e[6 q'
        autoload -Uz add-zsh-hook
        add-zsh-hook precmd _vi_prompt_beam
        # Builtin vi delete widgets refuse to delete past the last insert-mode
        # entry point (zshzle: vi-backward-delete-char), and ^? is unbound in
        # viins by default. Bind unrestricted equivalents (vim's behavior);
        # Backspace in normal mode moves left, like vim.
        bindkey -M viins '^H' backward-delete-char
        bindkey -M viins '^?' backward-delete-char
        bindkey -M viins '^W' backward-kill-word
        bindkey -M viins '^U' backward-kill-line
        bindkey -M vicmd '^H' vi-backward-char
        bindkey -M vicmd '^?' vi-backward-char

        setopt promptsubst
        PROMPT='%F{cyan}%~%f %# '
      '')

      (lib.mkOrder 1000 ''
        source ${direnvInit}

        # --- Functions ---
        ns() {
          if [[ $# -eq 0 ]]; then
            print -u2 -- 'usage: ns <package> [nix-shell args…]'
            return 1
          fi
          local pkg="$1"; shift
          nix shell "nixpkgs#$pkg" "$@"
        }

        # Warp directory — reads ~/.warprc (key:path format, backward compat).
        wd() {
          local config_file="$HOME/.warprc"
          if [[ ! -r "$config_file" ]]; then
            print -u2 -- "wd: no $config_file"
            return 1
          fi
          if [[ $# -eq 0 ]]; then
            local key target
            while IFS=':' read -r key target; do
              [[ -n "$key" ]] && print -P "%F{green}''${key}%f -> $target"
            done < "$config_file"
            return
          fi
          local target
          target=$(grep "^$1:" "$config_file" 2>/dev/null | cut -d':' -f2-)
          if [[ -n "$target" ]]; then
            cd "$target"
          else
            print -u2 -- "wd: unknown warp point '$1'"
            return 1
          fi
        }

        # Fuzzy man-page search: pick from `man -k .`, parse "page (section)",
        # and open the right page.
        fman() {
          local entry section page
          entry=$(man -k . 2>/dev/null | fzf --height=40% --query="$*")
          [[ -n "$entry" ]] || return 1
          page=''${entry%% (*}
          section=''${entry#*(}; section=''${section%%)*}
          man "$section" "$page"
        }
      '')

      (lib.mkOrder 1500 ''
        # --- Deferred plugins & prompt ---
        export DEJA_HIGHLIGHT_STYLE='fg=8,blink'
        export DEJA_CYCLE_KEY="^[^I"
        _init_deja() {
          if [[ -r "$HOME/.local/share/deja/init.zsh" ]]; then
            source "$HOME/.local/share/deja/init.zsh"
          else
            eval "$(${pkgs.deja}/bin/deja init zsh)"
          fi
        }
        zsh-defer -a _init_deja
        zsh-defer -a source ${pkgs.fzf}/share/fzf/key-bindings.zsh
        zsh-defer -a source ${pkgs.fzf}/share/fzf/completions.zsh
        zsh-defer -a source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

        if [[ "$TERM" != dumb ]]; then
          zsh-defer -12 source ${starshipInit}
        fi
        # Banner for interactive shells; fortune text is the sole message.
        toilet --font smbraille --termwidth "$(fortune -n 50 -s)"
      '')
    ];
  };

  # --- Packages needed by this module so it is self-contained even on a
  # --- headless `server` (where the GUI modules aren't pulled in).
  home.packages = [
    (import ../../packages/lsdot.nix { inherit pkgs; })
    pkgs.deja
    pkgs.toilet
    pkgs.fortune
    pkgs.bat
    pkgs.ripgrep
    pkgs.fzf
  ];
}