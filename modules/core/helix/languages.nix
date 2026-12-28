{
  flake.modules.homeManager.core = {
    pkgs,
    lib,
    ...
  }: {
    programs.helix = {
      extraPackages = with pkgs; [
        bash-language-server
        docker-compose-language-service
        dockerfile-language-server
        lua-language-server
        luau-lsp
        marksman
        taplo
        vscode-langservers-extracted # css, html, json
        yaml-language-server
      ];

      languages = {
        language-server = {
          codebook = {
            command = "${lib.getExe' pkgs.codebook "codebook-lsp"}";
            args = ["serve"];
          };

          nixd = {
            command = lib.getExe pkgs.nixd;
            args = ["--semantic-tokens=true"];
            config.nixd = let
              myFlake = "(builtins.getFlake (toString /home/spencer/.nix-config))";
              nixosOpts = "${myFlake}.nixosConfigurations.oak.options";
            in {
              nixpkgs.expr = "import ${myFlake}.inputs.nixpkgs { }";
              options = {
                nixos.expr = nixosOpts;
                home-manager.expr = "${nixosOpts}.home-manager.users.type.getSubOptions []";
                flake-parts.expr = "${myFlake}.debug.options";
                flake-parts2.expr = "${myFlake}.currentSystem.options";
              };
            };
          };

          rust-analyzer = {
            config.rust-analyzer = {
              cargo.loadOutDirsFromCheck = true;
              checkOnSave.command = "clippy";
              procMacro.enable = true;
              lens = {
                references = true;
                methodReferences = true;
              };
              completion.autoimport.enable = true;
              experimental.procAttrMacros = true;
            };
          };
        };

        language = [
          {
            name = "markdown";
            language-servers = ["marksman" "codebook"];
          }
          {
            name = "nix";
            auto-format = true;
            language-servers = ["nixd"];
            formatter = {
              command = "${lib.getExe pkgs.alejandra}";
              args = ["-q"];
            };
          }
        ];
      };
    };

    home.persistence."/persist".directories = [
      # system level dictionary
      ".config/codebook"
    ];
  };
}
