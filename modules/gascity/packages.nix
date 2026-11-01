# Gas City (gc) pinned to the release WeForge tested for the gascity-pilot
# change: the operator's machines run that release and no other, and Gas City
# is not in nixpkgs. This is the project's own release build, verified by its
# published SHA-256. The binary is static, so it needs no patching.
{
  stdenvNoCC,
  fetchurl,
}:
{
  gc = stdenvNoCC.mkDerivation rec {
    pname = "gascity";
    version = "1.5.1";
    src = fetchurl {
      url = "https://github.com/gastownhall/gascity/releases/download/v${version}/gascity_${version}_linux_amd64.tar.gz";
      sha256 = "3a405a5455eb6216f7f65d4516a614e4913d83bc8964df8800e0533ab2d40044";
    };
    sourceRoot = ".";
    installPhase = ''
      install -Dm755 gc "$out/bin/gc"
    '';
    meta.mainProgram = "gc";
  };
}
