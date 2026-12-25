#!/usr/bin/env python3
"""Packs a folder with AppxManifest.xml into an unsigned .msix, which is what Microsoft Store wants: it signs the game itself.
pack_msix.py FOLDER OUT.msix     Replaces makeappx, which only runs on Windows."""
import base64, hashlib, os, re, struct, sys, zlib
from xml.sax.saxutils import quoteattr

BLOCK = 65536
STAMP = (0, 0x5A21)          # 2025-01-01: the same input gives the same package
TYPES = {"exe": "application/x-msdownload", "dll": "application/x-msdownload", "png": "image/png", "txt": "text/plain", "xml": "application/vnd.ms-appx.manifest+xml"}

folder, target = sys.argv[1:3]
names = sorted(os.path.relpath(os.path.join(at, one), folder).replace(os.sep, "/") for at, _, files in os.walk(folder) for one in files if one != ".DS_Store")
assert "AppxManifest.xml" in names, "no manifest"
for name in names: assert re.fullmatch(r"[A-Za-z0-9._/-]+", name), "a name that would need escaping: " + name
names.sort(key=lambda name: name == "AppxManifest.xml")          # the manifest goes last, as makeappx does it
out = open(target, "wb")
table = []

def put(name, data, squeeze):
	"""Every 64 KB can be unpacked on its own; the block map keeps its hash and size, without the two bytes that end the stream."""
	packer = zlib.compressobj(9, zlib.DEFLATED, -15)
	blocks, body = [], []
	for at in range(0, len(data), BLOCK):
		piece = data[at:at + BLOCK]
		small = packer.compress(piece) + packer.flush(zlib.Z_FULL_FLUSH) if squeeze else piece
		blocks.append((base64.b64encode(hashlib.sha256(piece).digest()).decode(), len(small)))
		body.append(small)
	if squeeze: body.append(packer.flush(zlib.Z_FINISH))
	body = b"".join(body)
	raw = name.encode("ascii")
	fields = (20, 0, 8 if squeeze else 0, *STAMP, zlib.crc32(data), len(body), len(data), len(raw), 0)
	table.append((fields, out.tell(), raw))
	out.write(struct.pack("<IHHHHHIIIHH", 0x04034B50, *fields) + raw + body)
	return blocks, 30 + len(raw)

rows = []
for name in names:
	data = open(os.path.join(folder, name), "rb").read()
	squeeze = not name.endswith(".png")
	blocks, head = put(name, data, squeeze)
	rows.append("<File Name=%s Size=\"%d\" LfhSize=\"%d\">%s</File>" % (quoteattr(name.replace("/", "\\")), len(data), head,
		"".join("<Block Hash=\"%s\"%s/>" % (mark, " Size=\"%d\"" % size if squeeze else "") for mark, size in blocks)))
HEAD = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
put("AppxBlockMap.xml", (HEAD + '<BlockMap xmlns="http://schemas.microsoft.com/appx/2010/blockmap" HashMethod="http://www.w3.org/2001/04/xmlenc#sha256">%s</BlockMap>' % "".join(rows)).encode(), True)
ends = sorted({name.rsplit(".", 1)[1] for name in names})
put("[Content_Types].xml", (HEAD + '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">%s<Override PartName="/AppxBlockMap.xml" ContentType="application/vnd.ms-appx.blockmap+xml"/></Types>' % "".join('<Default Extension="%s" ContentType="%s"/>' % (end, TYPES[end]) for end in ends)).encode(), True)
start = out.tell()
for fields, at, raw in table: out.write(struct.pack("<IHHHHHHIIIHHHHHII", 0x02014B50, 20, *fields, 0, 0, 0, 0, at) + raw)
size = out.tell() - start
out.write(struct.pack("<IHHHHIIH", 0x06054B50, 0, 0, len(table), len(table), size, start, 0))
out.close()
print("%s: %d files, %.0f MB" % (target, len(names), os.path.getsize(target) / 1e6))
