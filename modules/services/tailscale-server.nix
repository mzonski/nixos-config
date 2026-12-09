{
  delib,
  host,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (delib)
    module
    boolOption
    portOption
    moduleOptions
    ;
  inherit (lib) concatStringsSep;
in
module {
  name = "services.tailscale-server";

  options = moduleOptions {
    enable = boolOption false;
    exporter = {
      enable = boolOption false;
      port = portOption 9250;
    };
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    lib.mkIf cfg.exporter.enable {
      homelab.monitoring.exporters.tailscale = {
        inherit (cfg.exporter) port;
        interval = "1m";
      };
      homelab.monitoring.exporters.tailscale-client = {
        address = "100.100.100.100"; # tailscaled client metrics served on the magic address
        port = 80;
        interval = "1m";
        labels.tailscale_machine = host.name;
      };
    };

  nixos.ifEnabled =
    { myconfig, cfg, ... }:
    lib.mkMerge [
      {
        networking.firewall.trustedInterfaces = [ "tailscale0" ];

        services.tailscale = {
          enable = true;
          package = pkgs.unstable.tailscale;
          useRoutingFeatures = "server";
          openFirewall = true;
          extraUpFlags = [
            "--advertise-exit-node"
            "--advertise-routes=${
              concatStringsSep "," ([ "10.0.0.0/24" ] ++ myconfig.homelab.networking.availableCidrIpSubnets)
            }"
          ];
        };
        environment.systemPackages = with pkgs; [ ethtool ];

        networking.localCommands = ''
          ip rule add to 100.64.0.0/10 lookup 52 priority 50
        '';

        services.networkd-dispatcher = {
          enable = true;
          rules."50-tailscale-optimizations" = {
            onState = [ "routable" ];
            script = ''
              ${pkgs.ethtool}/bin/ethtool -K br-home rx-udp-gro-forwarding on rx-gro-list off
            '';
          };
        };
      }
      (lib.mkIf cfg.exporter.enable {
        sops = {
          secrets = {
            tailscale_tailnet.sopsFile = host.secretsFile;
            tailscale_oauth_client_id.sopsFile = host.secretsFile;
            tailscale_oauth_client_secret.sopsFile = host.secretsFile;
          };
          templates.tailscale_exporter.content = ''
            TAILSCALE_TAILNET=${config.sops.placeholder.tailscale_tailnet}
            TAILSCALE_OAUTH_CLIENT_ID=${config.sops.placeholder.tailscale_oauth_client_id}
            TAILSCALE_OAUTH_CLIENT_SECRET=${config.sops.placeholder.tailscale_oauth_client_secret}
          '';
        };

        services.prometheus.exporters.tailscale = {
          inherit (cfg.exporter) port;
          enable = true;
          package = pkgs.unstable.prometheus-tailscale-exporter;
          environmentFile = config.sops.templates.tailscale_exporter.path;
        };
      })
    ];
}
