{
  lib,
  crystal,
  fetchFromGitHub,
  ...
}:
crystal.buildCrystalPackage rec {
  pname = "shellyplug-exporter";
  version = "3.3.0";

  src = fetchFromGitHub {
    owner = "d1ceward";
    repo = "shellyplug-exporter";
    tag = "v${version}";
    hash = "sha256-EFDPAwi15I+y21/2nO6rnGYBC2MP8IGNInLMmIMx8Sk=";
  };

  format = "crystal";

  crystalBinaries.shellyplug-exporter = {
    src = "src/shellyplug_exporter_run.cr";
    options = [
      "--release"
      "--no-debug"
    ];
  };

  doCheck = false;

  meta = with lib; {
    description = "Prometheus exporter for Shelly plugs";
    homepage = "https://github.com/d1ceward/shellyplug-exporter";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "shellyplug-exporter";
  };
}
