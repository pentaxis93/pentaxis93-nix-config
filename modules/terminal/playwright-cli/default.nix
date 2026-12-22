{
  lib,
  buildNpmPackage,
  makeWrapper,
  nodejs,
  playwright-driver,
}:
buildNpmPackage {
  pname = "playwright-cli";
  version = "0.1.23";
  src = lib.cleanSource ./.;

  # package.json overrides playwright and playwright-core to nixpkgs'
  # release, whose browsers the wrapper names.
  npmDepsHash = "sha256-iDOpcguDvU8rjWWpIkOAvGax4O6nHsaoKgp5KULaIqg=";
  dontNpmBuild = true;
  env.PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
  nativeBuildInputs = [ makeWrapper ];

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    node <<'JS'
    const { createRequire } = require('node:module');
    const cliRequire = createRequire(require.resolve('@playwright/cli/package.json'));
    const actual = cliRequire('playwright-core/package.json').version;
    const expected = '${playwright-driver.version}';
    if (actual !== expected)
      throw new Error(`playwright-core version mismatch: bundled ''${actual}, nixpkgs ''${expected}`);
    JS
    runHook postCheck
  '';

  # Nix owns the CLI's updates, so its own check, which asks npm for a newer
  # release when a browser is opened, is off.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/playwright-cli" "$out/bin"
    cp -r node_modules "$out/lib/playwright-cli/"
    makeWrapper ${nodejs}/bin/node "$out/bin/playwright-cli" \
      --set-default PLAYWRIGHT_BROWSERS_PATH ${playwright-driver.browsers} \
      --set-default NO_UPDATE_NOTIFIER 1 \
      --add-flags "$out/lib/playwright-cli/node_modules/@playwright/cli/playwright-cli.js"
    runHook postInstall
  '';

  passthru.browsers = playwright-driver.browsers;

  meta = {
    description = "Playwright CLI for browser automation";
    homepage = "https://github.com/microsoft/playwright-cli";
    license = lib.licenses.asl20;
    mainProgram = "playwright-cli";
  };
}
