# The library's reading tools, run as the catalogue's recipe runs them, on
# fixture EPUBs the check makes itself in both of the collection's forms: no
# private book reaches a check.
{
  runCommand,
  python3,
  ripgrep-all,
  ripgrep,
  pandoc,
  unzip,
  epub-utils,
}:
runCommand "library-tools"
  {
    nativeBuildInputs = [
      python3
      ripgrep-all
      ripgrep
      pandoc
      unzip
      epub-utils
    ];
  }
  ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME" "$TMPDIR/books"
    cd "$TMPDIR/books"
    for form in nav ncx; do
      python3 ${./make-fixture.py} "$form" "$form.epub"
      # --format raw, since --format plain prints nothing (CATALOGUE.md).
      epub-utils "$form.epub" toc --format raw | grep -q 'ch1.xhtml#fixture'
      unzip -p "$form.epub" OEBPS/ch1.xhtml | grep -q 'outbox fixture phrase'
    done
    # rga finds the phrase in both EPUBs, and any stderr means an incomplete search.
    rga --glob '*.epub' -l 'outbox fixture' . 2>"$TMPDIR/rga.err" | LC_ALL=C sort > "$TMPDIR/found"
    printf '%s\n' ./nav.epub ./ncx.epub | cmp - "$TMPDIR/found"
    test ! -s "$TMPDIR/rga.err"
    touch "$out"
  ''
