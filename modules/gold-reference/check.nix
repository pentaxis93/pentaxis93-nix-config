# The reference's PDF tools, run on a fixture PDF the check makes itself:
# no private file reaches a check.
{
  runCommand,
  python3,
  poppler-utils,
  tesseract,
}:
runCommand "gold-reference-tools"
  {
    nativeBuildInputs = [
      python3
      poppler-utils
      tesseract
    ];
  }
  ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    cd "$TMPDIR"
    python3 ${./make-fixture.py} fixture.pdf
    # The text is drawn as the reference draws it: no -layout, pages split on
    # form feeds, so the phrase is on the second page.
    pdftotext -enc UTF-8 fixture.pdf - > fixture.txt
    python3 -c 'import sys; pages = open(sys.argv[1], encoding="utf-8").read().split("\f"); assert "gold fixture phrase" in pages[1], pages' fixture.txt
    pdfinfo fixture.pdf | grep -Eqx 'Pages: +2'
    tesseract --list-langs | grep -qx eng
    touch "$out"
  ''
