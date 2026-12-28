{
  flake.modules.nixos.hosts-oak = {config, ...}: {
    services = {
      gradient = {
        enable = true;
        port = 47234;
        domain = "gradient.oak.decent.id";
        postgres.enable = true;
        worker.enable = true;
        eval.maxKeep = 3;
        reverseProxy.nginx = {
          enable = true;
          useACMEHost = "oak.decent.id";
          manageTls = false;
        };
        secrets = {
          cryptFile = config.sops.secrets.gradient-crypt.path;
          jwtFile = config.sops.secrets.gradient-jwt.path;
        };
      };
      # gradient default nginx config needs gixy exceptions
      nginx.checkConfig.skips = [
        "hash_without_default"
        "proxy_buffering_off"
        "proxy_set_header_redefinition"
        "try_files_is_evil_too"
        "worker_rlimit_nofile_vs_connections"
      ];
    };

    sops.secrets.gradient-crypt = {
      sopsFile = ../../../../../secrets/oak/secrets-gradient.yaml;
      key = "gradient-crypt";
      owner = "gradient";
      mode = "0400";
    };
    sops.secrets.gradient-jwt = {
      sopsFile = ../../../../../secrets/oak/secrets-gradient.yaml;
      key = "gradient-jwt";
      owner = "gradient";
      mode = "0400";
    };

    environment.persistence."/persist".directories = ["/var/lib/gradient"];
  };
}
