{ delib, inputs, ... }:
let
  inherit (delib)
    module
    boolOption
    intOption
    moduleOptions
    ;
  exporterName = "speedtest";
in
module {
  name = "services.exporters.${exporterName}";

  options = moduleOptions {
    enable = boolOption false;
    port = intOption 9798;
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    {
      homelab.monitoring.exporters.speedtest = {
        inherit (cfg) port;
        interval = "5m";
        timeout = "5m";
      };
    };

  nixos.always = {
    imports = [ inputs.nixZpkgs.nixosModules.speedtest-exporter ];
  };

  nixos.ifEnabled =
    { myconfig, cfg, ... }:
    {
      services.speedtest-exporter = {
        inherit (cfg) port;
        enable = true;
        cacheDuration = 5 * 60;
        openFirewall = true;
      };
    };
}
