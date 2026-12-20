{
  delib,
  host,
  inputs,
  config,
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
    ;
  serviceName = "proton-pfsense-updater";
in
module {
  name = "services.protonvpn-pfsense-updater";

  options = moduleOptions {
    enable = boolOption false;
    port = intOption 8100;
    subdomain = strOption "vpn";
    pfsense = {
      host = strOption "10.0.1.1";
      tunnel = strOption "tun_wg1";
      peerId = intOption 0;
      insecure = boolOption true;
    };
  };

  myconfig.ifEnabled =
    { cfg, ... }:
    {
      homelab.reverse-proxy.${serviceName} = {
        inherit (cfg) port subdomain;
        requireAuth = true;
        root = true;
        public = false;
      };
    };

  nixos.always.imports = [ inputs.nixZpkgs.nixosModules.proton-pfsense-updater ];

  nixos.ifEnabled =
    { cfg, ... }:
    {
      sops = {
        secrets = {
          protonvpn_username.sopsFile = host.secretsFile;
          protonvpn_password.sopsFile = host.secretsFile;
          pfsense_api_key.sopsFile = host.secretsFile;
          proton_pfsense_updater_reset_password.sopsFile = host.secretsFile;
        };
        templates.${serviceName}.content = ''
          PROTON_USERNAME=${config.sops.placeholder.protonvpn_username}
          PROTON_PASSWORD=${config.sops.placeholder.protonvpn_password}
          PFSENSE_API_KEY=${config.sops.placeholder.pfsense_api_key}
          PROTON_PFSENSE_UPDATER_RESET_PASSWORD=${config.sops.placeholder.proton_pfsense_updater_reset_password}
        '';
      };

      services.${serviceName} = {
        enable = true;
        package = inputs.nixZpkgs.packages.proton-pfsense-updater;
        listenPort = cfg.port;
        pfsense = {
          inherit (cfg.pfsense)
            host
            tunnel
            peerId
            insecure
            ;
        };
        environmentFile = config.sops.templates.${serviceName}.path;
      };
    };
}
