{
  delib,
  pkgs,
  ...
}:
let
  inherit (delib) module singleEnableOption;

  pkg = pkgs.solaar;
in
module {
  name = "hardware.logitech";

  options = singleEnableOption false;

  nixos.ifEnabled =

    { cfg, ... }:
    {
      programs.solaar = {
        enable = true;
        package = pkg;
      };

      hardware.logitech.wireless.enable = true;
      services.system76-scheduler.assignments."games".matchers = [
        "\"${pkg}/bin/.solaar-wrapped\""
        "\"${pkg}/bin/solaar-cli\""
        "\"${pkg}/bin/solaar\""
      ];

      services.udev.extraRules = ''
        # Disable power wakeup events for Logitech, Inc. Logi Bolt Receiver
        ACTION=="add", SUBSYSTEM=="usb", DRIVERS=="usb", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="c548", ATTR{power/wakeup}="disabled"
      '';
    };

  home.ifEnabled = {
    systemd.user.services.solaar = {
      Unit = {
        Description = "Solaar - Logitech Unifying Receiver configuration tool";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Install.WantedBy = [ "graphical-session.target" ];
      Service = {
        ExecStart = "${pkg}/bin/solaar --window=hide";
        Restart = "on-failure";
      };
    };
  };
}
