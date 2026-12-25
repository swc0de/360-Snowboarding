#!/usr/bin/env python3
"""Packs a Godot web export into one HTML file. Usage: pack_web.py <folder with game.wasm and the rest> <out.html>"""
import base64, gzip, json, pathlib, sys

here = pathlib.Path(__file__).parent / "web"
export, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
FILES = ["game.wasm", "game.pck", "game.audio.worklet.js", "game.audio.position.worklet.js"]

engine = (export / "game.js").read_text()
assert "</script" not in engine.lower() and "<!--" not in engine
blocks, sizes = [], {}
for name in FILES:
	raw = (here / "audio.js" if name == "game.audio.worklet.js" else export / name).read_bytes()
	sizes[name] = len(raw)
	small = base64.b64encode(gzip.compress(raw, 9, mtime=0)).decode()
	blocks.append(f'<script type="text/plain" id="file:{name}">{small}</script>')

notices = (export / "LICENCES.txt").read_text()
assert "</script" not in notices.lower() and "<!--" not in notices

page = (here / "page.html").read_text()
loader = (here / "loader.js").read_text().replace("@SIZES@", json.dumps(sizes))
# Longest last, and each marker once, so nothing inside a packed file is ever taken for a marker.
for mark, text in [("@ICON@", base64.b64encode((export / "game.icon.png").read_bytes()).decode()),
		("@NOTICES@", notices), ("@LOADER@", loader), ("@ENGINE@", engine), ("@FILES@", "\n".join(blocks))]:
	assert page.count(mark) == 1, mark
	page = page.replace(mark, text)
out.write_text(page)
size = out.stat().st_size
print(f"{out}: {size / 1e6:.1f} MB")
if size >= 100e6:
	sys.exit("Too big for GitHub, which takes files up to 100 MB.")
