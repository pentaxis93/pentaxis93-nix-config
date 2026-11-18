# epub-utils, the pin the library's tools were qualified against
# (pentaxis93-library README): it reads an EPUB's tables of contents and members.
{ python3Packages, fetchPypi }:
python3Packages.buildPythonApplication rec {
  pname = "epub-utils";
  version = "0.1.0a1";
  pyproject = true;
  src = fetchPypi {
    pname = "epub_utils";
    inherit version;
    hash = "sha256-OTDP1YscLlJt93S5TYAP/BljW16aEuIE0ZEEbtaWmH8=";
  };
  build-system = [ python3Packages.setuptools ];
  dependencies = with python3Packages; [
    click
    lxml
    packaging
    pygments
    pyyaml
  ];
  pythonImportsCheck = [ "epub_utils" ];
  meta.mainProgram = "epub-utils";
}
