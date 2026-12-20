{
  delib,
  inputs,
  system,
  ...
}:
delib.host {
  name = "tomato";
  rice = "homelab";
  type = "server";
  secretsFile = ./secrets.yaml;

  homeManagerSystem = system;
  home.home.stateVersion = "26.11";

  myconfig = {
    admin.username = "zonni";
    admin.disableSudoPasswordRequirement = true;

    hardware = {
      audio.enable = false;
      bluetooth.enable = false;
      block.defaultScheduler = "kyber";
      block.defaultSchedulerRotational = "bfq";
      storage = {
        enable = true;
        layout = "server_single_xfs";
        devices = [
          "/dev/disk/by-id/nvme-Lexar_SSD_NM710_500GB_NFS401R004945P2200"
        ];
        swapSize = "16G";
      };
    };

    features = {
      virt-manager.enable = false;
      docker.enable = true;

      zfs = {
        enable = true;
        snapshots = true;
        pools = [ "HOME" ];
        arc = {
          min = 4;
          max = 12;
        };
        encryptedDatasets = [
          {
            dataset = "HOME/Personal";
            passwordSopsKey = "personal_dataset_password";
            sopsFile = ./secrets.yaml;
          }
          {
            dataset = "HOME/Databases";
            passwordSopsKey = "personal_dataset_password";
            sopsFile = ./secrets.yaml;
          }
        ];
      };
    };

    homelab.enable = true;
    homelab.networking = {
      enable = true;
      defaultVlan = "home";
      defaultOctet = 3;
      vlans = {
        home.macAddress = "00:00:00:00:01:01";
        vpn.macAddress = "00:00:00:00:01:02";
      };
    };

    programs.web.it-tools.enable = true;

    services = {
      network-share-server = {
        enable = true;
        enableSamba = true;
        enableNfs = true;

        workgroup = "HOMELAB";
        serverString = "Homelab NAS";

        nfsAllowedNetworks = [
          "corn"
        ];

        shares = {
          media = {
            path = "/nas/media";
            type = "public";
            writeList = [
              "@nas-files"
              "zonni"
            ];
            nfsExtraConfig = [ "async" ];
          };

          files = {
            path = "/nas/files";
            type = "protected";
            validUsers = [ "zonni" ];
            # A zero group mask would cut off nginx's ACL entry on Public.
            sambaExtraConfig = {
              "create mask" = "0640";
              "directory mask" = "0750";
            };
          };

          personal = {
            path = "/nas/personal";
            type = "private";
            validUsers = [ "zonni" ];
            enableNfs = false;
          };

          # backups = {
          #   path = "/nas/backups";
          #   type = "private";
          #   validUsers = [
          #     "zonni"
          #     "backup-user"
          #   ];
          #   sambaExtraConfig = {
          #     "vfs objects" = "recycle";
          #     "recycle:repository" = ".recycle";
          #   };
          # };
        };

        nasGroups = {
          nas-files.gid = 2001;
          nas-torrents.gid = 2002;
        };
      };

      coolercontrol.enable = true;
      qbittorrent.enable = true;
      nginx = {
        enable = true;
        exporter.enable = true;
      };
      grafana.enable = true;
      postgres = {
        enable = true;
        exporter.enable = true;
      };
      pocket-id.enable = true;
      gitea.enable = true;
      vaultwarden.enable = true;
      tinyauth.enable = true;
      cloudflared.enable = false;
      cloudflared.tunnelId = "768b4452-ed2d-4651-a824-641514e83a62";
      prometheus.enable = true;
      influxdb.enable = true;
      uptime-kuma.enable = true;
      home-assistant.enable = true;
      exporters.speedtest.enable = true;
      exporters.node = {
        enable = true;
        collectors = [
          "systemd"
          "processes"
          "nfs"
          "nfsd"
        ];
      };
      hydra.enable = true;
      tailscale-server = {
        enable = true;
        exporter.enable = true;
      };
      postfix = {
        enable = true;
        exporter.enable = true;
      };
      smartd = {
        enable = true;
        exporter.enable = true;
        devices = [
          "/dev/sda"
          "/dev/sdb"
          "/dev/nvme0"
        ];
      };
      public-files = {
        enable = true;
        dir = "/nas/files/Public";
      };

      exporters.shellyplug = {
        enable = true;
        plugs = [
          {
            name = "PC";
            host = "10.0.3.10";
            authUsername = "admin";
            authPasswordSecret = "shelly_password";
          }
          {
            name = "Homelab";
            host = "10.0.3.31";
            authUsername = "admin";
            authPasswordSecret = "shelly_password";
          }
          {
            name = "Secondary Monitor";
            host = "10.0.3.11";
            authUsername = "admin";
            authPasswordSecret = "shelly_password";
          }
          {
            name = "Primary Monitor";
            host = "10.0.3.12";
            authUsername = "admin";
            authPasswordSecret = "shelly_password";
          }
          {
            name = "Power Brick";
            host = "10.0.3.13";
            authUsername = "admin";
            authPasswordSecret = "shelly_password";
          }
        ];
      };

      protonvpn-pfsense-updater.enable = true;

      exporters.shellytrv = {
        enable = true;
        gatewayHost = "10.0.3.30";
        passwordSecret = "shelly_password";
        trvs = [
          {
            name = "Bedroom";
            id = 200;
          }
          {
            name = "Living Room";
            id = 201;
          }
        ];
      };
    };
  };

  nixos = {
    nixpkgs.hostPlatform = system;
    system.stateVersion = "26.11";

    imports = [
      "${inputs.nixZpkgs.nixosHardware.path}/common/cpu/intel/alder-lake/default.nix"
      inputs.nixZpkgs.nixosHardware.modules.common-pc-ssd
    ];

    networking.firewall.enable = true;
  };

  home = {
    programs = {
      bash.enable = true;
      bat.enable = true;
    };
  };
}
