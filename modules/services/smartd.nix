{
  delib,
  lib,
  pkgs,
  ...
}:
let
  inherit (delib)
    module
    boolOption
    listOfOption
    str
    intOption
    strOption
    moduleOptions
    ;
  exporterGroup = "smartctl-exporter";
in
module {
  name = "services.smartd";

  options = moduleOptions {
    enable = boolOption false;
    devices = listOfOption str [ ];
    exporter = {
      enable = boolOption false;
      port = intOption 9633;
      listenAddress = strOption "0.0.0.0";
    };
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    lib.mkIf cfg.exporter.enable {
      homelab.monitoring.exporters.smart = {
        inherit (cfg.exporter) port;
        interval = "1h";
        timeout = "1h";
      };
    };

  nixos.ifEnabled =
    { cfg, ... }:
    lib.mkMerge [
      {
        services.smartd = {
          enable = true;
          autodetect = false;

          notifications.mail = {
            enable = true;
            recipient = "me@zonni.pl";
          };

          # Long test runs on the first Monday of the month, at 06:00
          # Short test runs every Monday except the first, at 08:00
          defaults.monitored = "-a -o on -s (L/../0[1-7]/1/06|S/../(0[89]|[12][0-9]|3[01])/1/08)";
          devices = map (device: { inherit device; }) cfg.devices;
        };
      }
      (lib.mkIf cfg.exporter.enable {
        services.prometheus.exporters.smartctl = {
          inherit (cfg.exporter) port listenAddress;
          enable = true;
          openFirewall = true;
          maxInterval = "30m";
          inherit (cfg) devices;

          user = "root";
          group = exporterGroup;
        };

        services.udev.extraRules = ''
          ACTION=="add", SUBSYSTEM=="nvme", KERNEL=="nvme[0-9]*", RUN+="${pkgs.acl}/bin/setfacl -m g:${exporterGroup}:rw /dev/$kernel"
          ACTION=="add", SUBSYSTEM=="block", KERNEL=="sd[a-z]*", RUN+="${pkgs.acl}/bin/setfacl -m g:${exporterGroup}:rw /dev/$kernel"
        '';
      })
    ];
}
