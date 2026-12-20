{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  python3Packages,
  ...
}:
buildHomeAssistantComponent rec {
  owner = "thedeemling";
  domain = "energa_my_meter";
  version = "2.4.6";

  src = fetchFromGitHub {
    owner = "thedeemling";
    repo = "hass-energa-my-meter";
    tag = "v${version}";
    hash = "sha256-5Xqvnydmz/3pxBnpyp8YzlP+eBOx6BMG0HA1/bG9EQw=";
  };

  dependencies = [
    python3Packages.lxml
    python3Packages.mechanize
  ];

  meta = {
    description = "Home Assistant integration for the Energa Operator \"Mój licznik\" portal";
    homepage = "https://github.com/thedeemling/hass-energa-my-meter";
    license = lib.licenses.unfree;
  };
}
