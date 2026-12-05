{
  lib,
  kernel,
  fetchFromGitHub,
  ...
}:
let
  # keep in sync with packages/astral-guard
  version = "0.3.1";
  isClang = kernel.stdenv.cc.isClang or false;
in
kernel.stdenv.mkDerivation {
  name = "astral_hwmon";
  version = version;

  src = fetchFromGitHub {
    owner = "ksokolowski";
    repo = "astral-hwmon";
    tag = "v${version}";
    sha256 = "sha256-4KIHezXsu0Q9XCl1sGcY457s2w0UpruhFref1N/ukyE=";
  };

  hardeningDisable = [ "pic" ];

  nativeBuildInputs = kernel.moduleBuildDependencies;

  buildFlags = [ "module" ];

  makeFlags =
    kernel.commonMakeFlags
    ++ [
      "INSTALL_MOD_PATH=${placeholder "out"}"
      "INSTALL_MOD_DIR=kernel/drivers/hwmon"
      "DEPMOD=true"
      "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    ]
    ++ lib.optionals isClang [
      "LLVM=1"
      "CC=clang"
    ];

  installFlags = [
    "-C"
    "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "M=$(PWD)/driver"
  ];

  installTargets = [ "modules_install" ];

  meta = with lib; {
    description = "Per-pin 12VHPWR monitoring for ASUS ROG Astral cards (${version})";
    homepage = "https://github.com/ksokolowski/astral-hwmon";
    license = licenses.gpl2Only;
    platforms = platforms.linux;
  };
}
