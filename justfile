set default-list := true
set lazy

hostname := `hostname -s`
iso_file_path := `just build-iso | jq -r '.[].outputs.out'` / "iso/*.iso"

# build config, make it default boot option, but do not activate until reboot
boot:
  nixos-rebuild boot --sudo --flake .#{{hostname}}

# build config, make it default boot option, and activate immediately
switch:
  nixos-rebuild switch --sudo --flake .#{{hostname}}

# build any host for validation (current host by default), do not link result, display json output
build-host target=hostname:
  nix build --no-link --json .#nixosConfigurations.{{target}}.config.system.build.toplevel

# build custom install / debug iso (./modules/hosts/iso/README.md), display json output
build-iso:
  nix build --no-link --json .#nixosConfigurations.iso.config.system.build.isoImage

# build default iso and write to a block device, specify a non-default iso file with "--iso"
[arg("iso_file", long="iso")]
write-iso block_device iso_file=iso_file_path:
  sudo cp -i {{iso_file}} {{block_device}}

# pin the warden home-assistant container image to the newest monthly tag (scripts/update-home-assistant.sh)
update-home-assistant:
  nix run .#update-home-assistant
