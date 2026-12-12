{ ... }:
{
  nixos.modules.desktop =
    { config, ... }:
    {
      sops = {
        age.keyFile = "${config.users.users.lucid.home}/.secrets/age.agekey";
        defaultSopsFile = ../secrets/secrets.yaml;
      };
    };

  homeManager.modules.desktop =
    { osConfig, ... }:
    {
      sops.age.keyFile = osConfig.sops.age.keyFile;
    };
}
