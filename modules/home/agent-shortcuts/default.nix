{ stdenvNoCC, python3 }:
stdenvNoCC.mkDerivation {
  pname = "agent-shortcuts";
  version = "1";
  src = ./.;
  buildInputs = [ python3 ];
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 cl "$out/bin/cl"
    install -Dm755 cx "$out/bin/cx"
    install -Dm644 agent_shortcuts.py "$out/lib/agent-shortcuts/agent_shortcuts.py"
    runHook postInstall
  '';
}
