{
  flake.modules.homeManager.desktop-applications = {
    pkgs,
    lib,
    ...
  }: {
    home.packages = [
      # TODO: disabled service management and patching, remove when fixed upstream
      # https://github.com/NixOS/nixpkgs/issues/587050#issuecomment-7146394872
      # pkgs.discord
      (pkgs.discord-canary.override
        {
          unwrappedDiscord = pkgs.discord-canary.unwrappedDiscord.overrideAttrs (old: {
            nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.jq];
            postInstall =
              (old.postInstall or "")
              + ''
                for app in $out/opt/*/; do
                  jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
                    "$app/resources/build_info.json" > build_info.json
                  install -m444 build_info.json "$app/resources/build_info.json"
                done
              '';
          });
        })
    ];

    home.persistence."/persist".directories = [
      ".config/discord"
    ];

    # systemd.user.services.discord = {
    #   Unit = {
    #     Description = "Discord";
    #     PartOf = "graphical-session.target";
    #     Requires = "wait-for-tray.service";
    #     After = [
    #       "graphical-session.target"
    #       "wait-for-tray.service"
    #     ];
    #   };
    #   Service.ExecStart = "${lib.getExe pkgs.discord}";
    #   Install.WantedBy = ["graphical-session.target"];
    # };
  };
}
