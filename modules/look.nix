{
  config,
  pkgs,
  ...
}: let
  # Look launcher (apt lookapp) on Hyprland. Its settings live in ~/.look, outside ~/.config.
  layerOpen = "hyprctl layers -j | jq -e '[.. | .namespace? // empty] | index(\"lookapp\")' >/dev/null";

  # look-toggle: open/close Look (Mod+Space)
  lookToggle = pkgs.writeShellScriptBin "look-toggle" ''
    # Look picks °F for en_US; en_GB gives °C
    LC_MEASUREMENT=en_GB.UTF-8 exec lookapp
  '';

  # look-submap (exec-once): Hyprland is in the "look" submap exactly while Look's layer is mapped,
  # where Ctrl+J/K move through results. Following layer events instead of polling after keys/clicks
  # keeps it right when Look closes and reopens by itself (settings save, folder picker).
  lookSubmap = pkgs.writeShellApplication {
    name = "look-submap";
    runtimeInputs = with pkgs; [socat];
    text = ''
      socat -U - "UNIX-CONNECT:''${XDG_RUNTIME_DIR}/hypr/''${HYPRLAND_INSTANCE_SIGNATURE}/.socket2.sock" |
        while IFS= read -r ev; do
          case "$ev" in
            "openlayer>>lookapp") hyprctl dispatch submap look >/dev/null ;;
            "closelayer>>lookapp") hyprctl dispatch submap reset >/dev/null ;;
          esac
        done
    '';
  };

  # look-nav ARROW LETTER: arrow key to Look if it is open, else give Ctrl+LETTER back to the app
  # look-nav actions: Look's own Ctrl+K (actions menu, e.g. "New Terminal"), which the submap took for Up
  lookNav = pkgs.writeShellApplication {
    name = "look-nav";
    runtimeInputs = with pkgs; [jq wtype];
    text = ''
      if [ "$1" = actions ]; then
        # Leave the submap so its Ctrl+K bind doesn't catch the synthetic key
        hyprctl dispatch submap reset >/dev/null
        wtype -M ctrl k -m ctrl
        exec hyprctl dispatch submap look >/dev/null
      fi
      if ${layerOpen}; then
        exec wtype -k "$1"
      fi
      hyprctl dispatch submap reset >/dev/null
      exec hyprctl dispatch sendshortcut "CTRL, $2, activewindow" >/dev/null
    '';
  };
in {
  home.packages = [lookToggle lookSubmap lookNav];
  home.file.".look/config".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dot-ccin/dotfiles/look/config";
}
