{ ... }:
{
  # Only things unique to the MacBook Air go here.
  homebrew = {
    brews = [
    ];

    casks = [
      "spotify"
      "bruno"
      # "porting-kit"
      # "jasp"
      "zen"
      "positron"
      "clion"
      # Official Ollama: bundles the MLX runtime (nixpkgs build lacks it).
      # The Nix-managed launchd agent runs its CLI; no need to open the app.
      "ollama-app"
      "zen"

      {
        name = "kanriapp/cask/kanri";
        trusted = true;
      }
    ];

    taps = [
    ];
  };
}
