{
  config,
  pkgs,
  ...
}: let
  # Look launcher (apt lookapp) on Hyprland. Its settings live in ~/.look, outside ~/.config.
  layerOpen = "hyprctl layers -j | jq -e '[.. | .namespace? // empty] | index(\"lookapp\")' >/dev/null";

  # look-toggle: open/close Look (Mod+Space). look-toggle sync: only re-check whether it is open.
  # While it is open Hyprland is in the "look" submap, where Ctrl+J/K move through results.
  lookToggle = pkgs.writeShellApplication {
    name = "look-toggle";
    runtimeInputs = with pkgs; [coreutils jq];
    text = ''
      before=closed
      if ${layerOpen}; then before=open; fi
      # sync (Escape/Enter/click) almost always closes Look: wait for that.
      # A closing layer stays in "hyprctl layers" during its fade-out, so one early check sees it open
      # and leaves Hyprland stuck in the look submap (Mod+H etc. do nothing).
      want=closed
      if [ "''${1:-}" != sync ]; then
        if [ "$before" = closed ]; then want=open; fi
        # Look picks °F for en_US; en_GB gives °C
        LC_MEASUREMENT=en_GB.UTF-8 lookapp
      fi
      now="$before"
      for _ in $(seq 30); do
        now=closed
        if ${layerOpen}; then now=open; fi
        if [ "$now" = "$want" ]; then break; fi
        sleep 0.05
      done
      if [ "$now" = open ]; then
        hyprctl dispatch submap look >/dev/null
      else
        hyprctl dispatch submap reset >/dev/null
      fi
    '';
  };

  # look-nav ARROW LETTER: arrow key to Look if it is open, else give Ctrl+LETTER back to the app
  lookNav = pkgs.writeShellApplication {
    name = "look-nav";
    runtimeInputs = with pkgs; [jq wtype];
    text = ''
      if ${layerOpen}; then
        exec wtype -k "$1"
      fi
      hyprctl dispatch submap reset >/dev/null
      exec hyprctl dispatch sendshortcut "CTRL, $2, activewindow" >/dev/null
    '';
  };
in {
  home.packages = [lookToggle lookNav];
  home.file.".look/config".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dot-ccin/dotfiles/look/config";
}
