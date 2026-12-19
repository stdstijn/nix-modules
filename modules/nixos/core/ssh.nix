# Remote access: every host is deployed and managed over SSH.
{
  services.openssh = {
    enable = true;
    settings = {
      # Keys only: a password can be guessed by anyone who reaches port 22, a private key can't.
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # Already the default; set explicitly so a module that turns it off causes a conflict
  # instead of silently opening every port.
  networking.firewall.enable = true;
}
