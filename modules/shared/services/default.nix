{
  config,
  lib,
  pkgs,
  hostname,
  ...
}:
let
  # General-purpose MoE (26B total, ~4B active per token), so it's fast.
  # NVFP4 MLX build; needs the official app's MLX runtime (see appOllama).
  gemmaModel = "gemma4:26b-nvfp4";
  gemmaAbliteratedModel = "huihui_ai/gemma-4-abliterated:31b";

  # The nixpkgs Ollama has no MLX runtime, so run the CLI bundled with the
  # official app (Homebrew cask "ollama-app", ziads-macbook-pro.nix) instead.
  appOllama = pkgs.writeShellScriptBin "ollama" ''
    exec /Applications/Ollama.app/Contents/Resources/ollama "$@"
  '';
  ollama = lib.getExe appOllama;
  # Served by the Ollama app (Homebrew cask), not a Nix-managed service.
  server = "http://127.0.0.1:11434";
  gemmaCommand =
    name: model:
    pkgs.writeShellScriptBin name ''
      export OLLAMA_HOST=${lib.escapeShellArg server}
      exec ${ollama} run ${lib.escapeShellArg model} "$@"
    '';
in
lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin && hostname == "ziads-macbook-pro") {
  home.packages = [
    (gemmaCommand "gemma" gemmaModel)
    (gemmaCommand "gemma-abliterated" gemmaAbliteratedModel)
  ];

  programs.opencode.settings = {
    model = "ollama/${gemmaModel}";
    provider.ollama = {
      name = "Ollama";
      npm = "@ai-sdk/openai-compatible";
      options.baseURL = "${server}/v1";
      models.${gemmaModel}.name = "Gemma 4 26B (MLX NVFP4)";
      models.${gemmaAbliteratedModel}.name = "Gemma 4 31B Abliterated";
    };
  };

  # Let Home Manager merge the configured model after Ollama writes config.toml.
  home.activation.ollamaChatgptModels =
    lib.hm.dag.entryBetween [ "codexMutableSettings" ] [ "writeBoundary" ]
      ''
        if [ -d "$HOME/.codex" ]; then
          run ${ollama} launch chatgpt --config --yes \
            --model ${lib.escapeShellArg gemmaModel} </dev/null \
            || echo "ollama launch chatgpt --config failed (is Ollama running?); rerun after switch" >&2
        fi

        # Codex uses the model with the smallest priority number as its catalog default.
        # Ollama puts its own models first each time it regenerates the catalog.
        (
          catalog="$HOME/.codex/ollama-launch-models.json"
          if [[ -f "$catalog" && ! -v DRY_RUN ]]; then
            tmp=$(mktemp "$catalog.XXXXXX")
            trap 'rm -f "$tmp"' EXIT
            if ${lib.getExe pkgs.jq} -e --arg model ${lib.escapeShellArg config.programs.codex.settings.model} '
              ([.models[] | select(.slug != $model) | .priority] | min) as $first
              | select($first != null and any(.models[]; .slug == $model and .priority >= $first))
              | (.models[] | select(.slug == $model) | .priority) = ($first - 1)
            ' "$catalog" > "$tmp"; then
              mv "$tmp" "$catalog"
            fi
          fi
        )
      '';
}
