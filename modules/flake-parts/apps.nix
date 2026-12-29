{
  perSystem = {pkgs, ...}: {
    apps.update-home-assistant = {
      type = "app";
      program = "${pkgs.writeShellApplication {
        name = "update-home-assistant";
        runtimeInputs = with pkgs; [curl jq git];
        text = builtins.readFile ../../scripts/update-home-assistant.sh;
      }}/bin/update-home-assistant";
    };
  };
}
