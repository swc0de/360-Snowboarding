	// The compressed bytes of one file, from the pieces that lie beside this page. A piece that breaks off
	// is asked for again, and carried on from where it stopped.
	const PARTS = @PARTS@;
	function packed(name) {
		async function* pieces() {
			for (const part of PARTS[name]) {
				let had = 0;
				for (let tries = 1; had < part.size; tries++) {
					try {
						const answer = await realFetch.call(window, part.file);
						// Some hosts send the front page in place of a file they lack.
						if (!answer.ok || (answer.headers.get('content-type') || '').startsWith('text/html')) {
							throw new Error(part.file + ' is missing (' + answer.status + ')');
						}
						const reader = answer.body.getReader();
						let at = 0;
						for (let got = await reader.read(); !got.done; got = await reader.read()) {
							const fresh = got.value.subarray(Math.max(had - at, 0));
							at += got.value.length;
							if (fresh.length) {
								had += fresh.length;
								yield fresh;
							}
						}
						if (had < part.size) {
							throw new Error(part.file + ' came incomplete');
						}
					} catch (err) {
						if (tries === 4) {
							console.error(err);
							say('The game could not be downloaded.\nPlease check the connection and reload the page.\n\n' + err.message);
							throw err;
						}
						await new Promise((next) => setTimeout(next, 1000 * tries));
					}
				}
			}
		}
		const all = pieces();
		return new ReadableStream({
			async pull(out) {
				const next = await all.next();
				next.done ? out.close() : out.enqueue(next.value);
			},
		});
	}
