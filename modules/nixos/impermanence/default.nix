# Root impermanence: state that isn't declared in the config or kept on purpose doesn't survive a
# reboot, so it can't build up unnoticed. Enabled with `my.impermanence.enable`.
{ config, lib, ... }:
{
  imports = [
    ./rollback.nix
    ./preservation.nix
  ];

  # The rollback replaces a subvolume by name, on the LUKS device that the disk layout sets up.
  config.assertions = lib.mkIf config.my.impermanence.enable [
    {
      assertion = config.my.disk.enable;
      message = "my.impermanence.enable needs the disk layout: set my.disk.enable.";
    }
  ];
}
