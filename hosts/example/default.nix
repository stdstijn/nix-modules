# Example host: shows how a host uses these modules, and lets you try them in a throwaway VM
# (`just vm`, then log in as henk, password hagelslag).
{
  imports = [
    ./hardware.nix
  ];

  networking.hostName = "kaasschaaf";

  my = {
    disk.device = "/dev/vda";
    user.name = "henk";
  };

  # A known password is fine in a throwaway VM only, so it is set for the VM variant alone. The
  # real system then has no way to log in, which NixOS refuses unless told it's intended: this
  # host is never installed.
  virtualisation.vmVariant.users.users.henk.password = "hagelslag";
  users.allowNoPasswordLogin = true;

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  # The NixOS release this host was FIRST installed with. It keeps defaults that touch existing
  # data (databases, state directories) stable. Never bump it on upgrades.
  system.stateVersion = "26.11";
}
