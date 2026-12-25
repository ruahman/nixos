# SST (serverless stack) CLI — not in nixpkgs, so we package the prebuilt release binary.
# To update: bump `version`, then run
#   nix store prefetch-file --json --unpack https://github.com/anomalyco/sst/releases/download/v<version>/sst-linux-x86_64.tar.gz
# and paste the hash below.
{
  lib,
  stdenvNoCC,
  fetchzip,
}:
stdenvNoCC.mkDerivation rec {
  pname = "sst";
  version = "4.17.2";

  src = fetchzip {
    url = "https://github.com/anomalyco/sst/releases/download/v${version}/sst-linux-x86_64.tar.gz";
    hash = "sha256-lv9cSIYA4Q61Fl9wPAhX8EzLmV1mrWgdgO7UtImlZA0=";
    stripRoot = false;
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 sst $out/bin/sst
    runHook postInstall
  '';

  meta = {
    description = "Build full-stack apps on your own infrastructure";
    homepage = "https://sst.dev";
    license = lib.licenses.mit;
    mainProgram = "sst";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
