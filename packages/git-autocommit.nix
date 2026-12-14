# packages/git-autocommit.nix
{ pkgs }:

pkgs.writeShellApplication {
  name = "update";
  # git and coreutils come from this wrapper's PATH; sudo (from
  # /run/wrappers/bin/sudo for setuid), nixos-rebuild, and llm are expected
  # to be on the ambient system PATH.
  runtimeInputs = [ pkgs.git pkgs.coreutils ];
  text = ''
    set -euo pipefail

    # Prevent running the entire script as root – sudo is used internally
    if [ "$(whoami)" = "root" ]; then
      echo "ERROR: Do not run this script with sudo. It will invoke sudo itself for nixos-rebuild." >&2
      exit 1
    fi

    HOST="$(uname -n)"
    echo "Building configuration for $HOST"

    # Must be inside the NixOS config repository
    cd /etc/nixos
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
      echo "ERROR: /etc/nixos is not a git repository." >&2
      exit 1
    fi

    # Stage everything
    git add .

    if git diff --cached --quiet; then
      echo "No changes to commit – rebuilding anyway…"
    fi

    if sudo nixos-rebuild switch --flake ".#$HOST" --keep-going; then
      echo "Rebuild successful."
      # Commit only when there are actually staged changes
      if ! git diff --cached --quiet; then
        # Cap the diff so huge refactors don't blow up llm's context or cost.
        # TODO: move commit message generation to an async local model on server.
        COMMIT_MSG=$(git diff --cached | head -c 32000 | llm -s "Write a concise one-line git commit message (under 72 chars, no markdown, no quotes) summarizing these staged changes:" 2>/dev/null || echo "Successful build on $HOST - $(date '+%Y-%m-%d %H:%M:%S')")
        echo "$COMMIT_MSG" | git commit -F -
        echo "Changes committed."
      else
        echo "No changes to commit."
      fi
    else
      echo "Rebuild FAILED." >&2
      # Check if there is anything to stash (staged, unstaged, or untracked)
      if ! git diff --quiet || ! git diff --cached --quiet || [ -n "$(git ls-files --others --exclude-standard)" ]; then
        echo "Stashing your current changes so you can recover them later..." >&2
        git stash push --include-untracked \
          -m "WIP before failed rebuild on $HOST $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Changes saved in stash. Use 'git stash list' and 'git stash pop' to retrieve them." >&2
      else
        echo "No local changes to stash." >&2
      fi
      exit 1
    fi
  '';
}