{
  flake.modules.homeManager.core = {pkgs, ...}: {
    # zero config packages
    home.packages = with pkgs; [
      bat # cat alternative with auto pager
      dust # du alternative
      eza # ls alternative
      fselect # file finder with sql-ish syntax
      jq # json parsing
      just
      ouch # file compression / decompression
      ripgrep # grep alternative
      yq-go # yaml parsing / editing

      alejandra # nix formatter
      dix # nix profile diffing
      nixd # nix lsp

      mpc # mpd cli client

      # hardware querying
      dmidecode
      pciutils
      usbutils
    ];

    stylix.targets = {
      bat.enable = true;
    };
  };
}
