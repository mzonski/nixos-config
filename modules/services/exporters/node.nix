{ delib, ... }:
let
  inherit (delib)
    module
    boolOption
    portOption
    listOfOption
    str
    moduleOptions
    ;
in
module {
  name = "services.exporters.node";

  options = moduleOptions {
    enable = boolOption false;
    port = portOption 9100;
    openFirewall = boolOption false;
    collectors = listOfOption str [
      "systemd"
      "processes"
    ];
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    {
      homelab.monitoring.exporters.node.port = cfg.port;
    };

  nixos.ifEnabled =
    { cfg, ... }:
    {
      services.prometheus.exporters.node = {
        inherit (cfg) port openFirewall;
        enable = true;
        enabledCollectors = cfg.collectors;
      };
    };
}
