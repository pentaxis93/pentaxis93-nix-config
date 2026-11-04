{ rustPlatform, jq }:
rustPlatform.buildRustPackage {
  pname = "agent-shortcuts";
  version = "0.1.0";
  src = ./.;
  cargoLock.lockFile = ./Cargo.lock;
  nativeCheckInputs = [ jq ];
}
