{ config
, lib
, pkgs
, hostname
, ...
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
  gemmaCommand = name: model: pkgs.writeShellScriptBin name ''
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

  # Not a home.file: Codex and Ollama both rewrite these files at runtime.
  home.activation.ollamaChatgptModels = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -d ${lib.escapeShellArg "${config.home.homeDirectory}/.codex"} ]; then
      run ${ollama} launch chatgpt --config --yes \
        --model ${lib.escapeShellArg gemmaModel} </dev/null \
        || echo "ollama launch chatgpt --config failed (is Ollama running?); rerun after switch" >&2
    fi
  '';
}
