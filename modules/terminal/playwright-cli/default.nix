{
  lib,
  buildNpmPackage,
  makeWrapper,
  nodejs,
  playwright-driver,
}:
buildNpmPackage {
  pname = "playwright-cli";
  version = "0.1.2";
  src = lib.cleanSource ./.;

  # CLI 0.1.2 originally uses core 1.59.0-alpha-1774912654000 via playwright.
  # Override both playwright and playwright-core to nixpkgs' 1.59.1 in package.json.
  npmDepsHash = "sha256-jKBz4+N7ILJ1uBH3hFeYZQOi3cnsQM8x/1GGPpRAjMI=";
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

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/playwright-cli" "$out/bin"
    cp -r node_modules "$out/lib/playwright-cli/"
    makeWrapper ${nodejs}/bin/node "$out/bin/playwright-cli" \
      --set-default PLAYWRIGHT_BROWSERS_PATH ${playwright-driver.browsers} \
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
