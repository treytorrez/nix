# =============================================================================
# lsdot — `ls` wrapper that dims dotfiles on a separate header line
# =============================================================================
{ pkgs }:

pkgs.writeShellApplication {
  name = "lsdot";
  runtimeInputs = [ pkgs.coreutils ];
  text = ''
    # --- Parse flags vs target paths -----------------------------------------
    paths=()
    plain_mode=1

    for arg in "$@"; do
      case "$arg" in
        --) break ;;
        -*[lR]*) plain_mode=0 ;;
        -*) ;;
        *) paths+=("$arg") ;;
      esac
    done

    # --- Compact gray dotfile header (TTY + single target + non-long mode) ---
    if [ -t 1 ] && [ "$plain_mode" -eq 1 ] && [ "''${#paths[@]}" -le 1 ]; then
      dir="''${paths[0]:-.}"
      shopt -s nullglob
      dots=("$dir"/.[!.]* "$dir"/..?*)
      shopt -u nullglob

      if [ "''${#dots[@]}" -gt 0 ]; then
        names=()
        for p in "''${dots[@]}"; do
          names+=("''${p##*/}")
        done
        printf '\033[90m%s\033[0m\n' "''${names[*]}"
      fi

      ls -FGA -I ".*" --color=auto "$@"
    else
      ls -FGA --color=auto "$@"
    fi
  '';
}
