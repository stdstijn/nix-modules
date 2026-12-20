# Root impermanence: state that isn't declared in the config or kept on purpose doesn't survive a
# reboot, so it can't build up unnoticed. Enabled with `my.impermanence.enable`.
{
  imports = [
    ./rollback.nix
    ./preservation.nix
  ];
}
