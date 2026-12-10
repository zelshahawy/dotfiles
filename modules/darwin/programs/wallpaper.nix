{ pkgs, config, ... }:
let
  # Folder of wallpapers to rotate through (kept outside the flake so large images stay out of git)
  wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";

  # How often to switch, in seconds
  interval = 3600;

  rotate = pkgs.writeShellScript "rotate-wallpaper" ''
    set -euo pipefail
    dir=${pkgs.lib.escapeShellArg wallpaperDir}
    [ -d "$dir" ] || exit 0

    current=$(${pkgs.desktoppr}/bin/desktoppr 2>/dev/null | head -n1 || true)

    # Pick a random image that isn't the current one
    next=$(/usr/bin/find "$dir" -maxdepth 1 -type f \
             \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.heic' \) \
             ! -path "$current" \
           | /usr/bin/awk 'BEGIN{srand()} {a[NR]=$0} END{if (NR) print a[int(rand()*NR)+1]}')

    [ -n "$next" ] || exit 0
    ${pkgs.desktoppr}/bin/desktoppr scale fill
    ${pkgs.desktoppr}/bin/desktoppr "$next"
  '';
in
{
  home.packages = [ pkgs.desktoppr ];

  launchd.agents.rotate-wallpaper = {
    enable = true;
    config = {
      ProgramArguments = [ "${rotate}" ];
      StartInterval = interval;
      RunAtLoad = true;
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/rotate-wallpaper.log";
    };
  };
}
