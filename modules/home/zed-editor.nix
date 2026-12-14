# zed-editor.nix — Zed editor configuration.
{
  pkgs,
  ...
}:
# === OpenRouter wrapper =========================================================
# Zed reads provider keys from its keychain or from environment variables
# (OPENROUTER_API_KEY for the built-in OpenRouter provider). Wrap the binary
# so the key is read from the sops-decrypted file at launch time; the secret
# itself never enters the Nix store.
let
  zedWithOpenRouter = pkgs.symlinkJoin {
    name = "zed-editor";
    paths = [ pkgs.zed-editor ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/zeditor" \
        --run 'if [ -r /run/secrets/openrouter-key ]; then export OPENROUTER_API_KEY="$(cat /run/secrets/openrouter-key)"; fi'
    '';
  };
in
# === Zed configuration ==========================================================
{
  programs.zed-editor = {
    enable = true;
    package = zedWithOpenRouter;
    extensions = [ "nix" "toml" "rust" "python" "markdown" ];
    userSettings = {
      # --- Language models -----------------------------------------------------
      # Zed only knows OpenRouter models that ship in its built-in list. The
      # "~...-latest" alias is not one of them, so register it explicitly.
      language_models = {
        open_router = {
          available_models = [
            {
              name = "~deepseek/deepseek-flash-latest";
              display_name = "DeepSeek Flash Latest";
              max_tokens = 1048576;
              max_output_tokens = 384000;
              supports_tools = true;
              supports_images = true;
              mode = {
                type = "thinking";
                budget_tokens = 16000;
              };
            }
          ];
        };
      };
      agent = {
        default_model = {
          provider = "openrouter";
          model = "~deepseek/deepseek-flash-latest";
          enable_thinking = true;
        };
      };

      # --- Editor behaviour -----------------------------------------------------
      buffer_line_height = "comfortable";
      relative_line_numbers = "enabled";
      autoscroll_on_clicks = false;
      vertical_scroll_margin = 5.0;
      which_key = {
        delay_ms = 200;
        enabled = true;
      };
      autosave = {
        after_delay = {
          milliseconds = 1000;
        };
      };
      hour_format = "hour12";
      vim_mode = true;
    };
  };
}