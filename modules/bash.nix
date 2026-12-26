_: {
  programs.bash = {
    enable = true;
    bashrcExtra = ''
      export PATH="$HOME/bin:$PATH"

    '';
    shellAliases = {
      c = "clear";
      neofetch = "fastfetch";
      rebuild = "maint-run rebuild"; # modules/maint.nix
    };
  };
}
