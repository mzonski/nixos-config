{
  delib,
  host,
  pkgs,
  inputs,
  ...
}:
delib.module {
  name = "appimage";

  options = delib.singleEnableOption host.isDesktop;

  nixos.always = {
    imports = [ inputs.nixZpkgs.nixosModules.nix-flatpak ];
  };

  nixos.ifEnabled =
    let
      mountOptions = [
        "ro"
        "x-gvfs-hide"
        "resolve-symlinks"
      ];
    in
    {
      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      services.flatpak = {
        enable = true;

        remotes = [
          {
            name = "flathub";
            location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
          }
        ];
        defaultOrigin = "flathub";

        uninstallUnmanaged = true;
        uninstallUnused = true;

        update = {
          onActivation = false;
          auto = {
            enable = true;
            onCalendar = "weekly";
          };
        };

        restartOnFailure = {
          enable = true;
          restartDelay = "60s";
          exponentialBackoff = {
            enable = true;
            steps = 10;
            maxDelay = "1h";
          };
        };

        overrides = {
          writeMode = "replace";
          pruneUnmanagedOverrides = true;

          settings.global = {
            Context = {
              filesystems = [
                "/usr/share/fonts:ro"
                "/usr/share/icons:ro"
                "/usr/share/themes:ro"
                "/nix/store:ro"
                "xdg-config/gtk-3.0:ro"
                "xdg-config/gtk-4.0:ro"
                "xdg-config/kdeglobals:ro"
                "xdg-data/icons:ro"
                "xdg-data/themes:ro"
              ];
              sockets = [
                "wayland"
                "fallback-x11"
                "pulseaudio"
              ];
            };
            Environment = {
              XCURSOR_PATH = "/run/host/user-share/icons:/run/host/share/icons";
            };
          };
        };
      };

      xdg.portal = {
        enable = true;
        xdgOpenUsePortal = true;
      };

      fonts.fontDir.enable = true;

      system.fsPackages = [ pkgs.bindfs ];

      fileSystems."/usr/share/fonts" = {
        device = "/run/current-system/sw/share/X11/fonts";
        fsType = "fuse.bindfs";
        options = mountOptions;
      };

      fileSystems."/usr/share/icons" = {
        device = "/run/current-system/sw/share/icons";
        fsType = "fuse.bindfs";
        options = mountOptions;
      };

      fileSystems."/usr/share/themes" = {
        device = "/run/current-system/sw/share/themes";
        fsType = "fuse.bindfs";
        options = mountOptions;
      };
    };
}
