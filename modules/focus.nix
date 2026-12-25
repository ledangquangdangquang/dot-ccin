{pkgs, ...}: {
  home.packages = [
    # Toggle focus mode: Firefox watches this flag and blocks entertainment pages (modules/firefox/focus-block.js)
    (pkgs.writeShellApplication {
      name = "focus-mode";
      runtimeInputs = with pkgs; [coreutils libnotify];
      text = ''
        flag="$XDG_RUNTIME_DIR/focus-mode"
        if [ -e "$flag" ]; then
          rm "$flag"
          msg="Off"
        else
          touch "$flag"
          msg="On · entertainment sites blocked"
        fi
        notify-send -a System -t 1500 -h string:x-dunst-stack-tag:focus-mode "Focus Mode" "$msg"
      '';
    })
  ];
}
