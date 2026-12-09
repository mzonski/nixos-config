{
  delib,
  config,
  lib,
  ...
}:
let
  inherit (delib)
    module
    boolOption
    portOption
    moduleOptions
    ;
in
module {
  name = "services.nginx";

  options = moduleOptions {
    enable = boolOption false;
    exporter = {
      enable = boolOption false;
      port = portOption 9113;
    };
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    lib.mkIf cfg.exporter.enable {
      homelab.monitoring.exporters.nginx.port = cfg.exporter.port;
    };

  nixos.ifEnabled =
    { myconfig, cfg, ... }:
    lib.mkMerge [
      {
        sops = {
          secrets.cloudflare_api_token_zonni_pl = { };
          templates.acme-config = {
            content = ''
              CLOUDFLARE_DNS_API_TOKEN=${config.sops.placeholder.cloudflare_api_token_zonni_pl}
            '';

            owner = "acme";
            group = "root";
          };
        };

        security.acme = {
          acceptTerms = true;
          defaults = {
            email = "me@zonni.pl";
            dnsProvider = "cloudflare";
            environmentFile = config.sops.templates.acme-config.path;
          };
        };

        networking = {
          firewall.allowedTCPPorts = [
            80
            443
          ];
        };

        users.users.nginx.extraGroups = [ "acme" ];

        services.nginx = {
          enable = true;
          recommendedProxySettings = true;
        };
      }
      (lib.mkIf cfg.exporter.enable {
        services.nginx.statusPage = true;
        services.prometheus.exporters.nginx = {
          inherit (cfg.exporter) port;
          enable = true;
        };
      })
    ];
}
