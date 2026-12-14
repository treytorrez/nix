{ ... }: {
  # delta as the pager + diff filter; vi/zsh-influenced merge conflict layout.
  programs.git = {
    enable = true;
    settings = {
      core = {
        pager = "delta";
      };

      interactive = {
        diffFilter = "delta --color-only";
      };

      delta = {
        # navigate = true — n/N move between diff hunks
        navigate = true;
      };

      merge = {
        conflictStyle = "zdiff3";
      };
    };
  };
}