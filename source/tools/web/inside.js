	// The compressed bytes of one packed file, a piece at a time so that the page keeps drawing.
	function packed(name) {
		const holder = document.getElementById('file:' + name);
		const text = holder.textContent;
		holder.remove();
		const STEP = 4 << 18;              // A multiple of four letters: whole bytes.
		let at = 0;
		return new ReadableStream({
			async pull(out) {
				const part = atob(text.substr(at, STEP));
				const bytes = new Uint8Array(part.length);
				for (let i = 0; i < part.length; i++) {
					bytes[i] = part.charCodeAt(i);
				}
				out.enqueue(bytes);
				at += STEP;
				if (at >= text.length) {
					out.close();
				}
				await new Promise((next) => setTimeout(next));
			},
		});
	}
