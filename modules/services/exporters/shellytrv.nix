{
  delib,
  host,
  inputs,
  config,
  lib,
  ...
}:
let
  inherit (delib)
    module
    moduleOptions
    boolOption
    strOption
    intOption
    portOption
    listOfOption
    submodule
    allowNull
    ;
  serviceName = "shellytrv-exporter";
  exporterName = "shellytrv";
in
module {
  name = "services.exporters.${exporterName}";

  options = moduleOptions {
    enable = boolOption false;
    port = portOption 9780;
    openFirewall = boolOption false;
    gatewayHost = strOption "";
    gatewayPort = allowNull (portOption null);
    passwordSecret = allowNull (strOption null);
    trvs = listOfOption (submodule {
      options = {
        name = strOption "";
        id = intOption 0;
      };
    }) [ ];
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    {
      homelab.monitoring.exporters.${exporterName}.port = cfg.port;
    };

  nixos.always.imports = [ inputs.nixZpkgs.nixosModules.shellytrv-exporter ];

  nixos.ifEnabled =
    { cfg, ... }:
    {
      sops.secrets = lib.optionalAttrs (cfg.passwordSecret != null) {
        ${cfg.passwordSecret}.sopsFile = host.secretsFile;
      };

      services.${serviceName} = {
        enable = true;
        gateway = {
          host = cfg.gatewayHost;
          port = cfg.gatewayPort;
        };
        listenPort = cfg.port;
        inherit (cfg) openFirewall trvs;
        passwordFile = lib.mkIf (cfg.passwordSecret != null) config.sops.secrets.${cfg.passwordSecret}.path;
      };
    };
}
