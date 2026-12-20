{
  delib,
  host,
  inputs,
  config,
  pkgs,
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
    listOfOption
    submodule
    allowNull
    ;
  serviceName = "shellyplug-exporter";
  exporterName = "shellyplug";
  defaultUsername = "admin";
in
module {
  name = "services.exporters.${exporterName}";

  options = moduleOptions {
    enable = boolOption false;
    port = intOption 9784;
    openFirewall = boolOption false;
    plugs = listOfOption (submodule {
      options = {
        name = strOption "";
        host = strOption "";
        port = intOption 80;
        authUsername = allowNull (strOption null);
        authPasswordSecret = allowNull (strOption null);
      };
    }) [ ];
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    {
      homelab.monitoring.exporters.shellyplug.port = cfg.port;
    };

  nixos.ifEnabled =
    { cfg, ... }:
    let
      plugConfig =
        plug:
        {
          inherit (plug) name host port;
        }
        // lib.optionalAttrs (plug.authUsername != null || plug.authPasswordSecret != null) {
          auth_username = if plug.authUsername != null then plug.authUsername else defaultUsername;
        }
        // lib.optionalAttrs (plug.authPasswordSecret != null) {
          auth_password = config.sops.placeholder.${plug.authPasswordSecret};
        };
      passwordSecrets = lib.unique (
        lib.filter (s: s != null) (map (plug: plug.authPasswordSecret) cfg.plugs)
      );
    in
    {
      assertions = [
        {
          assertion = cfg.plugs != [ ];
          message = "services.${serviceName}.plugs must contain at least one plug";
        }
      ];

      networking.firewall.allowedTCPPorts = lib.optional cfg.openFirewall cfg.port;

      sops = {
        secrets = lib.genAttrs passwordSecrets (_: {
          sopsFile = host.secretsFile;
        });
        templates."${serviceName}-config".content = builtins.toJSON {
          exporter_port = cfg.port;
          plugs = map plugConfig cfg.plugs;
        };
      };

      systemd.services.${serviceName} = {
        description = "Shelly Plug Prometheus exporter";
        wantedBy = [ "multi-user.target" ];
        after = [ "network-online.target" ] ++ lib.optional config.boot.zfs.enabled "zfs.target";
        wants = [ "network-online.target" ];
        requires = lib.optional config.boot.zfs.enabled "zfs.target";
        restartTriggers = [ config.sops.templates."${serviceName}-config".content ];

        serviceConfig = {
          Type = "simple";
          DynamicUser = true;
          LoadCredential = "config.yaml:${config.sops.templates."${serviceName}-config".path}";
          ExecStart = "${
            lib.getExe inputs.nixZpkgs.packages.shellyplug-exporter
          } run --config %d/config.yaml";
          Restart = "always";
          RestartSec = 5;

          # Hardening
          AmbientCapabilities = "";
          CapabilityBoundingSet = "";
          LockPersonality = true;
          MemoryDenyWriteExecute = false;
          NoNewPrivileges = true;
          PrivateDevices = true;
          PrivateTmp = "disconnected";
          PrivateUsers = true;
          ProcSubset = "pid";
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          ProtectSystem = "strict";
          RemoveIPC = true;
          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
          ];
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "~@privileged"
            "~@resources"
          ];
          UMask = "0077";
        };
      };
    };
}
