"""Write a two-page fixture PDF to argv[1].

Each page's lines are set in 10-point Helvetica, by the same construction as
the reference's own test fixtures; the second page holds a known phrase.
"""
import sys

PAGES = [
    "A fixture page that comes first.\nIts lines hold no phrase the check looks for.",
    "The gold fixture phrase sits on the second page.\nA second line follows it.",
]


def pdf_string(line):
    return "(" + line.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)") + ")"


def make_pdf(pages):
    objs = [b"<< /Type /Catalog /Pages 2 0 R >>"]
    kids = " ".join(f"{4 + 2 * i} 0 R" for i in range(len(pages)))
    objs.append(f"<< /Type /Pages /Kids [{kids}] /Count {len(pages)} >>".encode())
    objs.append(b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>")
    for i, text in enumerate(pages):
        if text:
            shown = " Tj T* ".join(pdf_string(line) for line in text.split("\n"))
            stream = f"BT /F1 10 Tf 12 TL 72 740 Td {shown} Tj ET".encode("latin-1")
        else:
            stream = b""
        objs.append(
            f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
            f"/Resources << /Font << /F1 3 0 R >> >> /Contents {5 + 2 * i} 0 R >>".encode()
        )
        objs.append(b"<< /Length %d >>\nstream\n" % len(stream) + stream + b"\nendstream")
    out = bytearray(b"%PDF-1.4\n")
    offsets = []
    for number, body in enumerate(objs, 1):
        offsets.append(len(out))
        out += b"%d 0 obj\n" % number + body + b"\nendobj\n"
    xref = len(out)
    out += b"xref\n0 %d\n0000000000 65535 f \n" % (len(objs) + 1)
    for offset in offsets:
        out += b"%010d 00000 n \n" % offset
    out += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(objs) + 1, xref)
    return bytes(out)


with open(sys.argv[1], "wb") as pdf:
    pdf.write(make_pdf(PAGES))
