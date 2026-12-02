{
  rustPlatform,
  coreutils,
  git,
  util-linux,
}:
rustPlatform.buildRustPackage {
  pname = "gold-reference-import";
  version = "0.1.0";
  src = ./.;
  cargoLock.lockFile = ./Cargo.lock;
  # The host's facts, as the program's constants: pentaxis93-gold-reference,
  # a private Radicle repository whose id is not a secret; the account whose
  # storage holds it; the group that reads the archive; and the archive.
  env = {
    GOLD_REFERENCE_RID = "z4CFipUnJ4Rro8efS5ypuJMK9Xwrx";
    GOLD_REFERENCE_ACCOUNT = "pentaxis93";
    GOLD_REFERENCE_GROUP = "gold-reference";
    GOLD_REFERENCE_ARCHIVE = "/var/lib/gold-reference";
    GOLD_REFERENCE_RUNUSER = "${util-linux}/bin/runuser";
    GOLD_REFERENCE_GIT = "${git}/bin/git";
    GOLD_REFERENCE_CAT = "${coreutils}/bin/cat";
  };
  meta.mainProgram = "gold-reference-import";
}
