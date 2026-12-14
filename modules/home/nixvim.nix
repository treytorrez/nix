# nixvim.nix — Neovim configured via the home-manager nixvim module.
#
# `inputs` is deliberately absent: Home Manager runs with `useGlobalPkgs = true`,
# so per-nixvim `nixpkgs.source`/`nixpkgs.config` overrides would be both ignored
# and conflicting. Nixvim therefore uses the global nixpkgs (already unfree-enabled
# at the top level).
{
  pkgs,
  ...
}:
{
  programs.nixvim = {
    # --- Global editor options -------------------------------------------
    enable = true;

    opts = {
      splitright = true;
      splitbelow = true;
      expandtab = true; # Use spaces instead of tabs
      tabstop = 2; # Tab width is 2 spaces
      shiftwidth = 2; # Indent by 2 spaces
      softtabstop = 2; # Tab key inserts 2 spaces
      exrc = true;
      signcolumn = "no";
      number = true;
      relativenumber = true;
      fillchars = "vert:▏";
      cursorline = true;
    };

    globals = {
      netrw_preview = 1;
      netrw_liststyle = 3;
      mapleader = " ";
    };

    # --- Performance -------------------------------------------------------
    performance.byteCompileLua = {
      enable = true;
      configs = true;
      initLua = true;
      nvimRuntime = true;
      plugins = true;
    };

    # Guard against cmp_nvim_lsp calling a removed vim.lsp API on load.
    extraConfigLua = ''
      vim.api.nvim_create_autocmd("User", {
        pattern = "VeryLazy",
        callback = function()
          local ok, cmp_nvim_lsp = pcall(require, "cmp_nvim_lsp")
          if ok then
            local orig = cmp_nvim_lsp._on_insert_enter
            cmp_nvim_lsp._on_insert_enter = function()
              local ok2 = pcall(vim.lsp.get_clients)
              if not ok2 then
                return
              end
              orig()
            end
          end
        end,
      })
    '';

    # Extra binaries exposed on nvim's PATH (e.g. the typst formatter).
    extraPackages = [ pkgs.typstyle ];

    # --- Plugins ------------------------------------------------------------
    plugins = {
      # Lazy-loading infrastructure
      lz-n.enable = true;

      # UI/UX
      lualine.enable = true;
      neoscroll.enable = true;
      auto-save.enable = true;
      tiny-inline-diagnostic.enable = true;
      luasnip.enable = true;
      colorizer.enable = true;
      mini-surround.enable = true;
      which-key = {
        enable = true;
        settings = {
          spec = [
            {
              __unkeyed = "<leader>f";
              group = "Find/File";
            }
            {
              __unkeyed = "<leader>g";
              group = "Git";
            }
            {
              __unkeyed = "<leader>l";
              group = "LSP";
            }
            {
              __unkeyed = "<leader>t";
              group = "Toggle";
            }
            {
              __unkeyed = "<leader>b";
              group = "Buffer";
            }
          ];
        };
      };
      lazygit.enable = true;
      telescope.enable = true;
      markview.enable = true;
      mini-icons = {
        enable = true;
        mockDevIcons = true;
      };
      mini-indentscope = {
        enable = true;
        settings = {
          symbol = "│";
          draw = {
            # Plain Lua *expression* (not a `return`): nix wraps option values
            # in parentheses, so a bare `return` would be invalid Lua and fail
            # the build ("unexpected symbol near 'return'").
            animation = pkgs.lib.mkLuaInline ''
              require("mini.indentscope").gen_animation.none()
            '';
          };
        };
      };

      # Completion
      cmp = {
        enable = true;
        autoEnableSources = true;
        settings = {
          sources = [
            { name = "nvim_lsp"; }
            { name = "path"; }
            { name = "buffer"; }
          ];
          mapping = {
            "<C-Space>" = "cmp.mapping.complete()";
            "<C-e>" = "cmp.mapping.close()";
            "<CR>" = "cmp.mapping.confirm({ select = true })";
            "<Tab>" = "cmp.mapping(cmp.mapping.select_next_item(), {'i', 's'})";
            "<S-Tab>" = "cmp.mapping(cmp.mapping.select_prev_item(), {'i', 's'})";
          };
        };
        filetype = {
          quarto = {
            sources = [
              { name = "nvim_lsp"; }
              { name = "path"; }
              { name = "buffer"; }
            ];
          };
          markdown = {
            sources = [
              { name = "nvim_lsp"; }
              { name = "path"; }
              { name = "buffer"; }
            ];
          };
        };
      };

      # Syntax highlighting
      treesitter = {
        enable = true;
        settings = {
          highlight.enable = true;
          indent.enable = true;
        };
        lazyLoad.settings = {
          event = [
            "BufReadPost"
            "BufNewFile"
          ];
        };
      };

      # LSP in markdown/quarto code blocks
      otter = {
        enable = true;
        autoActivate = false;
        lazyLoad.settings = {
          ft = [
            "quarto"
            "markdown"
          ];
        };
      };

      # Typst preview panel in the browser (depends on tinymist + websocat)
      typst-preview.enable = true;
    };

    # --- LSP Configuration ------------------------------------------------
    lsp = {
      servers = {
        "*" = {
          config = {
            capabilities = {
              textDocument = {
                semanticTokens = {
                  multilineTokenSupport = true;
                };
              };
            };
            root_markers = [ ".git" ];
          };
        };
        sqruff = {
          enable = true;
          config = {
            cmd = [
              "sqruff"
              "lsp"
            ];
            filetypes = [
              "sql"
            ];
          };
        };

        harper_ls = {
          enable = true;
          config = {
            cmd = [
              "harper-ls"
              "--stdio"
            ];
            filetypes = [
              "markdown"
              "text"
              "tex"
              "typst"
            ];
          };
        };

        # Go — `vim.lsp.enable` (used by nixvim) only starts the server when a
        # buffer with one of these filetypes is opened.
        gopls = {
          enable = true;
          packageFallback = true;
          config = {
            cmd = [ "gopls" ];
            filetypes = [
              "go"
              "gomod"
              "gowork"
              "gotmpl"
            ];
            root_markers = [
              "go.work"
              "go.mod"
              ".git"
            ];
            settings = {
              gopls = {
                "ui.completion.usePlaceholders" = true;
                "ui.semanticTokens" = true;
                "ui.inlayhint.hints" = {
                  assignVariableTypes = true;
                  compositeLiteralFields = true;
                  compositeLiteralTypes = true;
                  constantValues = true;
                  functionTypeParameters = true;
                  parameterNames = true;
                  rangeVariableTypes = true;
                };
                # Staticcheck is useful but expensive; keep it off for CPU.
                "ui.diagnostic.staticcheck" = false;
                "ui.diagnostic.analyses" = {
                  unusedparams = true;
                  shadow = true;
                };
              };
            };
          };
        };

        # Rust — rust-analyzer is the official, full-featured Rust LSP. It is
        # the heaviest part of this setup; `checkOnSave = false` keeps it
        # lighter by not running `cargo check` on every save.
        rust_analyzer = {
          enable = true;
          packageFallback = true;
          # Needs cargo/rustc to understand Cargo projects, rustfmt for format.
          cargo.enable = true;
          rustc.enable = true;
          rustfmt.enable = true;
          config = {
            cmd = [ "rust-analyzer" ];
            filetypes = [ "rust" ];
            root_markers = [
              "Cargo.toml"
              "rust-project.json"
              ".git"
            ];
            settings = {
              "rust-analyzer" = {
                checkOnSave = false;
                cargo.allFeatures = true;
                procMacro.enable = true;
                completion.autoimport.enable = true;
                lens.enable = true;
                inlayHints = {
                  bindingModeHints.enable = true;
                  closureReturnTypeHints.enable = "with_block";
                  lifetimeElisionHints.enable = "skip_trivial";
                };
              };
            };
          };
        };

        # Python
        basedpyright = {
          enable = true;
          packageFallback = true;
          config = {
            cmd = [
              "basedpyright-langserver"
              "--stdio"
            ];
            filetypes = [ "python" ];
            root_markers = [
              "pyproject.toml"
              "setup.py"
              "setup.cfg"
              "requirements.txt"
              "pyrightconfig.json"
            ];
          };
        };

        # Nix
        nil = {
          enable = true;
          packageFallback = true;
          config = {
            cmd = [ "nil" ];
            filetypes = [ "nix" ];
            root_markers = [
              "flake.nix"
              "flake.lock"
              "default.nix"
              "shell.nix"
            ];
          };
        };

        # Lua
        lua_ls = {
          enable = true;
        };

        # Typst
        tinymist = {
          enable = true;
        };
      };
    };

    # --- Keybindings (Spacemacs style) --------------------------------------
    keymaps = [
      # ===== LSP Operations (l) =====
      {
        mode = "n";
        key = "<leader>ld";
        action = "<cmd>lua vim.lsp.buf.definition()<cr>";
        options.desc = "Go to definition";
      }
      {
        mode = "n";
        key = "<leader>lD";
        action = "<cmd>lua vim.lsp.buf.declaration()<cr>";
        options.desc = "Go to declaration";
      }
      {
        mode = "n";
        key = "<leader>lr";
        action = "<cmd>lua vim.lsp.buf.references()<cr>";
        options.desc = "Find references";
      }
      {
        mode = "n";
        key = "<leader>li";
        action = "<cmd>lua vim.lsp.buf.implementation()<cr>";
        options.desc = "Go to implementation";
      }
      {
        mode = "n";
        key = "<leader>lh";
        action = "<cmd>lua vim.lsp.buf.hover()<cr>";
        options.desc = "Hover documentation";
      }
      {
        mode = "n";
        key = "<leader>ls";
        action = "<cmd>lua vim.lsp.buf.signature_help()<cr>";
        options.desc = "Signature help";
      }
      {
        mode = "n";
        key = "<leader>la";
        action = "<cmd>lua vim.lsp.buf.code_action()<cr>";
        options.desc = "Code actions";
      }
      # Diagnostics float lives under `<leader>lk` — it was `<leader>ldi`,
      # which collided with `<leader>ld` (goto definition).
      {
        mode = "n";
        key = "<leader>lk";
        action = "<cmd>lua vim.diagnostic.open_float()<cr>";
        options.desc = "View diagnostics";
      }
      {
        mode = "n";
        key = "<leader>lf";
        action = "<cmd>lua vim.lsp.buf.format()<cr>";
        options.desc = "Format buffer";
      }
      {
        mode = "n";
        key = "<leader>ln";
        action = "<cmd>lua vim.lsp.buf.rename()<cr>";
        options.desc = "Rename symbol";
      }

      # ===== Insert-mode word editing =====
      # Keep `<C-w>` disabled (deleting a whole word backward while typing is
      # too easy to hit by accident); expose the standard ctrl+backspace and
      # ctrl+delete behavior instead.
      {
        mode = "i";
        key = "<C-w>";
        action = "<Nop>";
        options.desc = "Disabled Ctrl-w in insert mode";
      }
      {
        mode = "i";
        key = "<C-BS>";
        action = "<C-w>";
        options.desc = "Delete word backward";
      }
      {
        mode = "i";
        key = "<C-Del>";
        action = "<C-o>dw";
        options.desc = "Delete word forward";
      }

      # ===== File/Find Operations (f) =====
      {
        mode = "n";
        key = "<leader>ff";
        action = "<cmd>Telescope find_files<cr>";
        options.desc = "Find files";
      }
      {
        mode = "n";
        key = "<leader>fg";
        action = "<cmd>Telescope live_grep<cr>";
        options.desc = "Grep files";
      }
      {
        mode = "n";
        key = "<leader>fb";
        action = "<cmd>Telescope buffers<cr>";
        options.desc = "Find buffers";
      }
      {
        mode = "n";
        key = "<leader>fh";
        action = "<cmd>Telescope help_tags<cr>";
        options.desc = "Help tags";
      }
      {
        mode = "n";
        key = "<leader>fr";
        action = "<cmd>Telescope oldfiles<cr>";
        options.desc = "Recent files";
      }

      # ===== Git Operations (g) =====
      {
        mode = "n";
        key = "<leader>gg";
        action = "<cmd>LazyGit<cr>";
        options.desc = "LazyGit";
      }
      {
        mode = "n";
        key = "<leader>gsp";
        action = "<cmd>!git stash pop<cr>";
        options.desc = "Git stash pop";
      }
      {
        mode = "n";
        key = "<leader>gl";
        action = "<cmd>LazyGitLog<cr>";
        options.desc = "Log";
      }

      # ===== Buffer Operations (b) =====
      {
        mode = "n";
        key = "<leader>bd";
        action = "<cmd>bdelete<cr>";
        options.desc = "Delete buffer";
      }
      {
        mode = "n";
        key = "<leader>bn";
        action = "<cmd>bnext<cr>";
        options.desc = "Next buffer";
      }
      {
        mode = "n";
        key = "<leader>bp";
        action = "<cmd>bprevious<cr>";
        options.desc = "Previous buffer";
      }

      # ===== Quick access (no prefix) =====
      {
        mode = "n";
        key = "K";
        action = "<cmd>lua vim.lsp.buf.hover()<cr>";
        options.desc = "LSP Hover";
      }
      {
        mode = "n";
        key = "gd";
        action = "<cmd>lua vim.lsp.buf.definition()<cr>";
        options.desc = "Go to definition";
      }
      {
        mode = "n";
        key = "gr";
        action = "<cmd>lua vim.lsp.buf.references()<cr>";
        options.desc = "Find references";
      }
    ];
  };
}