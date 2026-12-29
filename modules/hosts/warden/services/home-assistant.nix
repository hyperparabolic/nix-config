{
  flake.modules.nixos.hosts-warden = {...}: {
    # deploying home-assistant as an OCI container
    # usb zigbee radio and config directory must exist
    virtualisation.oci-containers = {
      backend = "podman";
      containers.homeassistant = {
        ports = [
          # web client
          "8123:8123"
          # sonos change events
          "1400:1400"
          # homekit bridge
          "21063:21063"
        ];
        volumes = [
          "/persist/home-assistant/config:/config"
          "/run/dbus:/run/dbus:ro"
          "/var/run/avahi-daemon/socket:/var/run/avahi-daemon/socket"
        ];
        environment.TZ = "America/Chicago";
        image = "ghcr.io/home-assistant/home-assistant:2026.12";
        extraOptions = [
          "--cap-add=CAP_NET_ADMIN"
          "--cap-add=CAP_NET_RAW"
          "--cap-add=CAP_NET_BIND_SERVICE"
          "--device=/dev/ttyUSB0:/dev/ttyUSB0"
        ];
      };
    };

    services.avahi = {
      enable = true;
      settings.reflector.enable-reflector = true;
    };

    networking.firewall.allowedTCPPorts = [
      # sonos change events
      1400
      # homekit bridge
      21063
    ];

    services = {
      nginx.virtualHosts."ha.warden.decent.id" = {
        forceSSL = true;
        useACMEHost = "warden.decent.id";
        locations."/" = {
          proxyPass = "http://localhost:8123";
          proxyWebsockets = true;
        };
      };
    };
  };
}
