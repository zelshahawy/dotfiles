{
  config,
  lib,
  pkgs,
  hostname,
  ...
}:
let
  qwenModel = "qwen3.8:27b-q8_0";
  # MoE (3B active params): much faster per token than dense Qwen.
  # 8-bit MLX build; needs the official app's MLX runtime (see appOllama).
  nemoModel = "nemotron-cascade-2:30b-a3b-mxfp8";

  # The nixpkgs Ollama has no MLX runtime, so run the CLI bundled with the
  # official app (Homebrew cask "ollama-app", ziads-macbook-pro.nix) instead.
  appOllama = pkgs.writeShellScriptBin "ollama" ''
    exec /Applications/Ollama.app/Contents/Resources/ollama "$@"
  '';
  models = [
    nemoModel
    qwenModel
  ];
  ollama = lib.getExe config.services.ollama.package;
  server = "http://${config.services.ollama.host}:${toString config.services.ollama.port}";

  ensureModel = pkgs.writeShellApplication {
    name = "ollama-ensure-models";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      config.services.ollama.package
    ];
    text = ''
      export OLLAMA_HOST=${lib.escapeShellArg server}

      # launchd can start this job before the Ollama server is ready.
      for ((attempt = 0; attempt < 60; attempt++)); do
        if curl --fail --silent --max-time 2 "$OLLAMA_HOST/api/version" >/dev/null; then
          for model in ${lib.escapeShellArgs models}; do
            if ! ollama show "$model" >/dev/null 2>&1; then
              ollama pull "$model"
            fi
          done
          exit 0
        fi
        sleep 1
      done

      printf '%s\n' 'Ollama did not start; run nemo or qwen to retry the model download.' >&2
      exit 1
    '';
  };
in
lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin && hostname == "ziads-macbook-pro") {
  services.ollama = {
    enable = true;
    package = appOllama;
    host = "127.0.0.1";
    environmentVariables = {
      # Leave memory for macOS and the conversation on the 64 GB MacBook Pro.
      OLLAMA_CONTEXT_LENGTH = "32768";
      # 2 slots: agent tools (OpenCode) fire side requests, e.g. titles, that
      # would otherwise evict the main conversation cache and force full re-reads.
      OLLAMA_NUM_PARALLEL = "2";
      OLLAMA_MAX_LOADED_MODELS = "1";
    };
  };

  home.packages = [
    (pkgs.writeShellScriptBin "qwen" ''
      export OLLAMA_HOST=${lib.escapeShellArg server}
      exec ${ollama} run ${lib.escapeShellArg qwenModel} --think=true "$@"
    '')
    (pkgs.writeShellScriptBin "nemo" ''
      export OLLAMA_HOST=${lib.escapeShellArg server}
      exec ${ollama} run ${lib.escapeShellArg nemoModel} --think=true "$@"
    '')
  ];

  programs.opencode.settings = {
    model = "ollama/${nemoModel}";
    provider.ollama = {
      name = "Ollama";
      npm = "@ai-sdk/openai-compatible";
      options.baseURL = "${server}/v1";
      models.${nemoModel}.name = "Nemotron Cascade 2 (MLX 8-bit)";
      models.${qwenModel}.name = "Qwen3.8 27B (Q8)";
    };
  };

  launchd.agents.ollama.config = {
    StandardOutPath = "${config.home.homeDirectory}/Library/Logs/ollama.log";
    StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/ollama.log";
  };

  # Fetch missing weights in the background, outside the Nix store/build.
  launchd.agents.ollama-models = {
    enable = true;
    config = {
      ProgramArguments = [ (lib.getExe ensureModel) ];
      RunAtLoad = true;
      ProcessType = "Background";
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/ollama-models.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/ollama-models.log";
    };
  };
}
