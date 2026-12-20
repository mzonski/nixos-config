{
  delib,
  config,
  lib,
  pkgs,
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
    str
    ;
  serviceName = "hass";
in
module {
  name = "services.home-assistant";

  options = moduleOptions {
    enable = boolOption false;
    configDir = strOption "/nas/database/home-assistant";
    port = intOption 8123;
    extraComponents = listOfOption str [
      "met"
      "radio_browser"
      "esphome"
      "shelly"
      "google_translate"
    ];
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    {
      homelab.db.${serviceName} = {
        type = "postgres";
      };
      homelab.reverse-proxy.${serviceName} = {
        port = cfg.port;
        root = true;
        requireAuth = false;
      };
      user.groups = [ serviceName ];
      homelab.users.db = [ serviceName ];
    };

  nixos.ifEnabled =
    { myconfig, cfg, ... }:
    {
      users.users.${serviceName}.uid = lib.mkForce 970;
      users.groups.${serviceName}.gid = lib.mkForce 970;

      systemd.tmpfiles.rules = [
        "d ${cfg.configDir} 0770 ${serviceName} ${serviceName} - -"
      ];

      systemd.services.home-assistant = {
        after = [
          "postgresql.service"
          "zfs.target"
        ];
        requires = [
          "postgresql.service"
          "zfs.target"
        ];
        serviceConfig.ReadWritePaths = [ cfg.configDir ];
      };

      services.home-assistant = {
        enable = true;
        configDir = cfg.configDir;
        extraComponents = cfg.extraComponents;
        extraPackages = python3Packages: [ python3Packages.psycopg2 ];
        customComponents = [ pkgs.local.hass-energa-my-meter ];

        config = {
          default_config = { };
          homeassistant = {
            name = "Home";
            unit_system = "metric";
            time_zone = config.time.timeZone;
          };
          http = {
            server_host = "127.0.0.1";
            server_port = cfg.port;
            use_x_forwarded_for = true;
            trusted_proxies = [
              "127.0.0.1"
              "::1"
            ];
          };
          recorder = {
            db_url = "postgresql://@/${serviceName}?host=/run/postgresql&port=${toString myconfig.services.postgres.port}";
            purge_keep_days = 30;
          };
        };
      };
    };
}
