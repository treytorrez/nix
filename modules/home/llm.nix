{ lib, ... }: {
  # Default LLM backend: DeepSeek on OpenRouter.
  home.file.".config/io.datasette.llm/default_model.txt".text = "openrouter/~deepseek/deepseek-flash-latest";

  # Write the OpenRouter key into llm's keyring when the secret exists.
  home.activation.create-llm-keys = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    KEY_FILE="/run/secrets/openrouter-key"
    TARGET="$HOME/.config/io.datasette.llm/keys.json"
    if [ -f "$KEY_FILE" ]; then
      KEY=$(cat "$KEY_FILE")
      umask 077
      mkdir -p "$(dirname "$TARGET")"
      printf '{\n  "// Note": "This file stores secret API credentials. Do not share!",\n  "openrouter": "%s"\n}\n' "$KEY" > "$TARGET"
    fi
  '';
}