#!/usr/bin/env python3
"""Packs a Godot web export for playing.
pack_web.py <folder with game.wasm and the rest> <out.html>    everything in one page, which runs from disk
pack_web.py <folder with game.wasm and the rest> <out folder>  a page and its files, none over 20 MB, for a web host"""
import base64, gzip, hashlib, json, pathlib, sys

here = pathlib.Path(__file__).parent / "web"
export, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
one_page = out.suffix == ".html"
FILES = ["game.wasm", "game.pck", "game.audio.worklet.js", "game.audio.position.worklet.js"]
PART = 20_000_000      # Cloudflare takes files up to 25 MiB.

engine = (export / "game.js").read_text()
assert "</script" not in engine.lower() and "<!--" not in engine
blocks, sizes, parts = [], {}, {}
if not one_page:
	(out / "game").mkdir(parents=True, exist_ok=True)
	for old in (out / "game").glob("game.*.bin"):
		old.unlink()
for name in FILES:
	raw = (here / "audio.js" if name == "game.audio.worklet.js" else export / name).read_bytes()
	sizes[name] = len(raw)
	small = gzip.compress(raw, 9, mtime=0)
	if one_page:
		blocks.append(f'<script type="text/plain" id="file:{name}">{base64.b64encode(small).decode()}</script>')
		continue
	parts[name] = []
	for i in range(0, len(small), PART):
		piece = small[i:i + PART]
		# Named after what is in it, so that a browser never mixes pieces of two versions.
		file = f"game/{name}.{i // PART + 1}.{hashlib.sha256(piece).hexdigest()[:10]}.bin"
		(out / file).write_bytes(piece)
		parts[name].append({"file": file, "size": len(piece)})

notices = (export / "LICENCES.txt").read_text()
assert "</script" not in notices.lower() and "<!--" not in notices

page = (here / "page.html").read_text()
packed = (here / ("inside.js" if one_page else "beside.js")).read_text().replace("@PARTS@", json.dumps(parts))
loader = (here / "loader.js").read_text().replace("@PACKED@", packed).replace("@SIZES@", json.dumps(sizes))
if not one_page:
	page = page.replace("<!-- The game: gzip, then base64. Put here by tools/pack_web.py. -->\n@FILES@\n", "")
	(out / "_headers").write_text("/game/*\n  Cache-Control: public, max-age=31536000, immutable\n")
# Longest last, and each marker once, so nothing inside a packed file is ever taken for a marker.
for mark, text in [("@ICON@", base64.b64encode((export / "game.icon.png").read_bytes()).decode()),
		("@NOTICES@", notices), ("@LOADER@", loader), ("@ENGINE@", engine), ("@FILES@", "\n".join(blocks))]:
	assert page.count(mark) == (one_page or mark != "@FILES@"), mark
	page = page.replace(mark, text)
if one_page:
	out.write_text(page)
	size = out.stat().st_size
	print(f"{out}: {size / 1e6:.1f} MB")
	if size >= 100e6:
		sys.exit("Too big for GitHub, which takes files up to 100 MB.")
else:
	(out / "index.html").write_text(page)
	for f in sorted(p for p in out.rglob("*") if p.is_file()):
		print(f"{f}: {f.stat().st_size / 1e6:.1f} MB")
