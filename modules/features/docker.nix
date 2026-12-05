{
  delib,
  lib,
  pkgs,
  ...
}:

let
  inherit (delib) module singleEnableOption;
in
module {
  name = "features.docker";

  options = singleEnableOption false;

  myconfig.ifEnabled.user.groups = [ "docker" ];

  nixos.ifEnabled =
    { myconfig, ... }:
    let
      inherit (myconfig.admin) username;
    in
    {
      users.groups.docker = { };
      boot.kernel.sysctl."net.ipv4.ip_forward" = "1";

      boot.kernelParams = [ "cgroup_enable=cpuset" ];

      # Permit only me to run rootless docker
      systemd.user.services.docker.unitConfig.ConditionUser = lib.mkForce username;

      virtualisation.docker = {
        storageDriver = "btrfs"; # TODO: condition?
        rootless = {
          enable = true;
          setSocketVariable = true;
        };

        daemon.settings = {
          data-root = "/home/${username}/.docker/"; # TODO: persist
          userland-proxy = false;
          experimental = true;
          ipv6 = true;
          fixed-cidr-v6 = "fd00::/80";
          metrics-addr = "0.0.0.0:9323";
          log-driver = "json-file";
          log-opts.max-size = "10m";
          log-opts.max-file = "10";
        };

        extraPackages = with pkgs; [ nftables ];
      };
    };
}
