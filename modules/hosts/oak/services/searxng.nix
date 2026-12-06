{
  flake.modules.nixos.hosts-oak = {config, ...}: {
    services = {
      searx = {
        enable = true;
        environmentFile = config.sops.secrets.searxng.path;
        settings = {
          # Disable the brave engine family: its result links are opaque
          # http:///go/v1/... tokens with no resolvable target (Brave
          # anti-scraping redirect), so they can't be cited as sources.
          # Re-enable if searxng implements resolving the tokens.
          use_default_settings = {
            engines.remove = [
              "brave"
              "brave.images"
              "brave.videos"
              "brave.news"
            ];
          };
          general = {
            instance_name = "decent search";
          };
          search = {
            autocomplete = "duckduckgo";
            default_lang = "en";
            safe_search = 0;
            formats = ["html" "json"];
          };
          server = {
            port = 8888;
            bind_address = "0.0.0.0";
            image_proxy = true;
          };
          ui = {
            infinite_scroll = true;
            theme_args.simple_style = "dark";
          };
        };
      };

      nginx.virtualHosts."search.oak.decent.id" = {
        forceSSL = true;
        useACMEHost = "oak.decent.id";
        locations."/" = {
          # port gets configured via web ui during setup
          proxyPass = "http://localhost:${toString config.services.searx.settings.server.port}";
        };
      };
    };

    sops.secrets.searxng = {
      sopsFile = ../../../../secrets/oak/secrets-searxng.yaml;
    };
  };
}
