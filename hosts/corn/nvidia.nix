{
  delib,
  config,
  inputs,
  pkgs,
  lib,
  ...
}:

delib.host {
  name = "corn";

  myconfig.user.groups = [ "video" ];

  nixos = {
    imports = [
      inputs.nixZpkgs.nixosHardware.modules.common-gpu-nvidia
    ];

    boot.kernelParams = [
      "video=HDMI-A-2:d"
      "video=HDMI-A-3:d"
    ];

    boot.blacklistedKernelModules = [ "nouveau" ];

    environment.systemPackages = with pkgs; [
      vdpauinfo
      nvtopPackages.nvidia
      nvitop
    ];

    hardware.graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        libvdpau-va-gl
        libGL
        egl-wayland
      ];
    };

    hardware.nvidia = {
      open = true;
      videoAcceleration = true;
      gsp.enable = true;
      modesetting.enable = true;
      nvidiaPersistenced = true;

      powerManagement = {
        enable = true;
        finegrained = true;
        kernelSuspendNotifier = true;
      };

      prime = {
        offload.enable = true;
        sync.enable = false;
        reverseSync.enable = false;
        allowExternalGpu = false;

        amdgpuBusId = "PCI:71:0:0";
        nvidiaBusId = "PCI:1:0:0";
      };

      #package = config.boot.kernelPackages.nvidiaPackages.latest;
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
        version = "620.85.02";
        sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
        sha256_aarch64 = "sha256-h30YwEDEoCJG7wpY3zQ9xgajWTrbn8NCvEnm/Tb4vfI=";
        openSha256 = "sha256-pMAfJikevW482raBJdRBfqMwP9tJemA2znTVJRumPCo=";
        settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
        persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
      };
    };

    systemd.services.nvidia-settings-persist = lib.mkIf config.hardware.nvidia.nvidiaPersistenced {
      description = "Apply persistent NVIDIA GPU settings";
      wantedBy = [ "multi-user.target" ];
      after = [ "nvidia-persistenced.service" ];
      requires = [ "nvidia-persistenced.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${config.hardware.nvidia.package.bin}/bin/nvidia-smi -pl 540";
      };
    };

    specialisation.vfio.configuration = {
      myconfig.features.virt-manager.vfio-passtrough = {
        enable = lib.mkForce true;
        autoBindDevices = true;
      };

      boot.blacklistedKernelModules = [
        "nvidia"
        "nvidia_drm"
        "nvidia_modeset"
        "nvidia_uvm"
        "nvidiafb"
      ];

      services.xserver.videoDrivers = lib.mkForce [ "amdgpu" ];
      hardware.nvidia.prime.offload.enable = lib.mkForce false;
      hardware.nvidia.nvidiaPersistenced = lib.mkForce false;
      hardware.nvidia.modesetting.enable = lib.mkForce false;
      hardware.nvidia.powerManagement.enable = lib.mkForce false;
      hardware.nvidia.powerManagement.finegrained = lib.mkForce false;
    };
  };
}
