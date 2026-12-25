# song-release, the job that uploads each live song of the Escape Wheel once,
# built from escapewheel.org's main at the commit flake.nix pins, with the
# crate's tests run in the build. The wrapper sets PATH, and does not prefix
# it, so that the job runs only what its closure holds: ffmpeg and ffprobe,
# git and gh for the take tool, ssh for a remote git reaches over SSH, sh and
# stty, and gc with the tools gc runs beside itself, as modules/gascity.nix
# gives them to the supervisor. It also carries the two usage opt-outs that
# module gives every gc, and names the take tool, copied beside the binary.
{
  lib,
  rustPlatform,
  makeWrapper,
  src,
  gc,
  bd,
  dolt,
  ffmpeg-headless,
  git,
  gh,
  openssh,
  coreutils,
  bash,
  jq,
  tmux,
  util-linux,
  procps,
  lsof,
}:
rustPlatform.buildRustPackage {
  pname = "song-release";
  version = "0.1.0";
  inherit src;
  cargoLock.lockFile = "${src}/Cargo.lock";
  cargoBuildFlags = [
    "-p"
    "song-release"
  ];
  cargoTestFlags = [
    "-p"
    "song-release"
  ];
  nativeBuildInputs = [ makeWrapper ];
  postInstall = ''
    install -Dm0555 tools/take-release.sh $out/libexec/song-release/take-release.sh
    wrapProgram $out/bin/song-release \
      --set PATH ${
        lib.makeBinPath [
          ffmpeg-headless
          git
          gh
          openssh
          gc
          bd
          dolt
          coreutils
          bash
          jq
          tmux
          util-linux
          procps
          lsof
        ]
      } \
      --set SONG_RELEASE_TAKE $out/libexec/song-release/take-release.sh \
      --set DO_NOT_TRACK 1 \
      --set GC_DISABLE_USAGE_METRICS 1
  '';
  meta.mainProgram = "song-release";
}
