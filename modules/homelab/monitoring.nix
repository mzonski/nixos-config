{ delib, ... }:
let
  inherit (delib)
    module
    moduleOptions
    attrsOfOption
    attrsOption
    allowNull
    noDefault
    portOption
    strOption
    submodule
    ;
in
module {
  name = "homelab.monitoring";

  options = moduleOptions {
    exporters = attrsOfOption (submodule {
      options = {
        port = noDefault (portOption null);
        address = allowNull (strOption null); # defaults to the host name
        job = allowNull (strOption null); # defaults to the attribute name
        interval = allowNull (strOption null);
        timeout = allowNull (strOption null);
        labels = attrsOption { };
      };
    }) { };
  };
}
