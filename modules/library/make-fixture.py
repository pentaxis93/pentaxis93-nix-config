"""Write a fixture EPUB to argv[2], in the form argv[1] names.

"nav" is an EPUB 3 book with a navigation document; "ncx" is an EPUB 2 book
with an NCX only, as the collection's Manning books are. One chapter holds a
known phrase.
"""
import sys
import zipfile

form, path = sys.argv[1], sys.argv[2]
assert form in ("nav", "ncx")

CONTAINER = """<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>
"""
METADATA = """  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="id">urn:uuid:00000000-0000-4000-8000-000000000000</dc:identifier>
    <dc:title>Library Fixture</dc:title>
    <dc:language>en</dc:language>
    <meta property="dcterms:modified">2026-11-18T00:00:00Z</meta>
  </metadata>
"""
OPF_NAV = f"""<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">
{METADATA}  <manifest>
    <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine><itemref idref="ch1"/></spine>
</package>
"""
OPF_NCX = f"""<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="2.0" unique-identifier="id">
{METADATA}  <manifest>
    <item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine toc="ncx"><itemref idref="ch1"/></spine>
</package>
"""
NAV = """<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">
<head><title>Contents</title></head>
<body><nav epub:type="toc"><ol><li><a href="ch1.xhtml#fixture">Fixture chapter</a></li></ol></nav></body>
</html>
"""
NCX = """<?xml version="1.0" encoding="utf-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head><meta name="dtb:uid" content="urn:uuid:00000000-0000-4000-8000-000000000000"/></head>
  <docTitle><text>Library Fixture</text></docTitle>
  <navMap>
    <navPoint id="p1" playOrder="1">
      <navLabel><text>Fixture chapter</text></navLabel>
      <content src="ch1.xhtml#fixture"/>
    </navPoint>
  </navMap>
</ncx>
"""
CHAPTER = """<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
<head><title>Fixture chapter</title></head>
<body><h1 id="fixture">Fixture chapter</h1><p>The outbox fixture phrase sits here.</p></body>
</html>
"""

members = [("META-INF/container.xml", CONTAINER), ("OEBPS/ch1.xhtml", CHAPTER)]
if form == "nav":
    members += [("OEBPS/content.opf", OPF_NAV), ("OEBPS/nav.xhtml", NAV)]
else:
    members += [("OEBPS/content.opf", OPF_NCX), ("OEBPS/toc.ncx", NCX)]

with zipfile.ZipFile(path, "w") as book:
    book.writestr(zipfile.ZipInfo("mimetype"), "application/epub+zip", zipfile.ZIP_STORED)
    for name, text in members:
        book.writestr(name, text, zipfile.ZIP_DEFLATED)
