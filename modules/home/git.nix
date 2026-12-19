# Git, signing every commit and tag with an SSH key: unlike a GPG key, it carries no name or e-mail.
{
  programs.git = {
    enable = true;
    signing = {
      format = "ssh";
      signByDefault = true;
    };
  };
}
