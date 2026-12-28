{
  flake.modules.nixos.reverse-proxy = {...}: {
    services = {
      nginx = {
        enable = true;
        recommendedTlsSettings = true;
        recommendedProxySettings = true;
        recommendedGzipSettings = true;
        recommendedOptimisation = true;
      };
      nginx.checkConfig.skips = [
        # <host>.decent.id without service returns a functionally random site, this is fine.
        "default_server_flag"
        # openssl version is new enough, ignore PQC warnings
        "ssl_ecdh_curve"
      ];
    };
    networking.firewall.allowedTCPPorts = [80 443];
  };
}
