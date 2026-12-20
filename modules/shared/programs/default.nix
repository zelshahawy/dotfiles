{ ... }:
{
  imports = [
    ./git.nix
    ./neovim
    ./tmux.nix
    ./zsh.nix
    ./kitty.nix
    ./ghosty.nix
    ./starship.nix
    ./helix.nix
  ];

  programs.atuin = {
    enable = true;
    flags = [ "--disable-up-arrow" ];
  };
  programs.bat.enable = true;
  programs.btop.enable = true;
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
  };
  programs.eza = {
    enable = true;
    icons = "auto";
  };
  programs.fd.enable = true;
  programs.fzf.enable = true;
  programs.lazygit.enable = true;
  programs.go.enable = true;
  programs.nh.enable = true;
  programs.ripgrep.enable = true;
  programs.vim.enable = true;
  programs.zoxide.enable = true;
  programs.uv.enable = true;
  programs.tealdeer = {
    enable = true;
    enableAutoUpdates = false;
  };
  programs.alacritty.enable = true;

  programs.fzf.historyWidget.command = "";

  # AI stuff
  programs.claude-code = {
    enable = true;
    settings = {
      model = "opus";
      effortLevel = "high";
      tui = "fullscreen";
      enabledPlugins = {
        "pyright-lsp@claude-plugins-official" = true;
        "rust-analyzer-lsp@claude-plugins-official" = true;
        "gopls-lsp@claude-plugins-official" = true;
        "clangd-lsp@claude-plugins-official" = true;
      };
      # No "Co-Authored-By: Claude" in commits or PR descriptions.
      includeCoAuthoredBy = false;
      attribution = {
        commit = "";
        pr = "";
      };
    };
  };
  programs.opencode = {
    enable = true;
    settings = {
      autoupdate = false;
    };

    tui = {
      theme = "tokyonight";
    };

  };

  programs.codex = {
    enable = true;
    # Merge into the writable ~/.codex/config.toml instead of replacing it,
    # so the Codex app can keep saving trust levels, plugins, MCP servers, etc.
    mutableSettings = true;
    settings = {
      model = "gpt-6.3-astra";
    };
  };
  programs.difftastic = {
    enable = true;
    git.enable = true;
  };

  # open source ID
  programs.zed-editor = {
    enable = true;
    # Zed has no built-in Lean support; the extension runs `lake serve` via elan.
    extensions = [
      "lean4"
      "toml"
    ];
    # Show parameter hints while typing call arguments, like lsp_signature.nvim.
    userSettings.auto_signature_help = true;
  };
}
