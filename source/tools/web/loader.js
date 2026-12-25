// Starts the game from what is packed into this page. Nothing is fetched: the engine asks for its files by
// name, and gets them from the <script type="text/plain"> blocks above.
(function () {
	'use strict';
	const SIZES = @SIZES@;               // Unpacked size of every file, for the progress bar.
	const cover = document.getElementById('cover');
	const words = document.getElementById('words');
	const bar = document.getElementById('bar');
	const canvas = document.getElementById('canvas');

	function say(text) {
		words.textContent = text;
		bar.style.display = 'none';
		cover.hidden = false;
	}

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

	function unpack(name) {
		const kind = name.endsWith('.wasm') ? 'application/wasm' : name.endsWith('.js') ? 'text/javascript' : 'application/octet-stream';
		return new Response(packed(name).pipeThrough(new DecompressionStream('gzip')), { headers: { 'content-type': kind } });
	}

	// The two ways the engine reads its files.
	const realFetch = window.fetch;
	window.fetch = function (what, ...rest) {
		return Object.hasOwn(SIZES, what) ? Promise.resolve(unpack(what)) : realFetch.call(window, what, ...rest);
	};
	if (window.AudioWorklet) {
		const realAdd = AudioWorklet.prototype.addModule;
		AudioWorklet.prototype.addModule = async function (what, ...rest) {
			if (Object.hasOwn(SIZES, what)) {      // as a data: address, because Chrome refuses blob: ones to a page opened from disk
				what = 'data:text/javascript,' + encodeURIComponent(await unpack(what).text());
			}
			return realAdd.call(this, what, ...rest);
		};
	}

	// The engine asks after a service worker, which a page opened from disk cannot have. The answer is no, not an error.
	if (location.protocol === 'file:' && navigator.serviceWorker) {
		navigator.serviceWorker.getRegistration = () => Promise.resolve(undefined);
	}

	// The sound. A browser keeps quiet until the first key or click, and complains if asked before that.
	let sound = null;
	const realResume = AudioContext.prototype.resume;
	AudioContext.prototype.resume = function () {
		const active = navigator.userActivation;
		return active && !active.hasBeenActive ? Promise.resolve() : realResume.call(this);
	};
	window.AudioWorkletNode = class extends AudioWorkletNode {
		constructor(...all) {
			super(...all);
			if (all[1] === 'godot-processor') {
				sound = this;
			}
		}
	};
	const wake = () => sound && !document.hidden && sound.context.state === 'suspended' && sound.context.resume();
	for (const what of ['pointerdown', 'keydown', 'pointerup', 'keyup']) {
		window.addEventListener(what, wake, true);
	}
	// The game stands still while its tab is out of sight, so the sound does too.
	document.addEventListener('visibilitychange', () => {
		if (sound) {
			document.hidden ? sound.context.suspend() : wake();
		}
	});

	// The letters on this keyboard, by where they are.
	const letters = {};
	if (navigator.keyboard && navigator.keyboard.getLayoutMap) {
		navigator.keyboard.getLayoutMap().then((map) => map.forEach((letter, code) => { letters[code] = letter; })).catch(() => {});
	}
	window.addEventListener('keydown', (e) => {
		if (/^Key[A-Z]$/.test(e.code) && /^\p{L}$/u.test(e.key)) {
			letters[e.code] = e.key;
		}
	}, true);

	// Esc means "pause" here, not "leave the full screen", where the browser lets a page say so.
	const lock = navigator.keyboard && navigator.keyboard.lock;
	document.addEventListener('fullscreenchange', () => {
		if (lock) {
			document.fullscreenElement ? navigator.keyboard.lock(['Escape']).catch(() => {}) : navigator.keyboard.unlock();
		}
	});

	// What src/core/web.gd calls.
	window.game = {
		escLeaves: !lock,
		mayFill: () => !navigator.userActivation || navigator.userActivation.isActive,
		letter: (code) => letters[code] || '',
		rumble(pad, weak, strong, seconds) {
			const it = (navigator.getGamepads()[pad] || {}).vibrationActuator;
			if (it && it.playEffect) {
				it.playEffect('dual-rumble', { duration: seconds * 1000, weakMagnitude: weak, strongMagnitude: strong }).catch(() => {});
			}
		},
		// Mixes this many seconds ahead, to play on while the game is too busy building a slope.
		hold(seconds) {
			if (!sound || sound.context.state !== 'running') {
				return;
			}
			const piece = 512 * sound.channelCount;
			const pieces = Math.ceil(seconds * sound.context.sampleRate / 512);
			sound.port.postMessage({ cmd: 'ahead', data: piece * pieces });
			for (let i = 0; i < pieces; i++) {
				sound.port.onmessage({ data: { cmd: 'read', data: piece } });
			}
		},
		release: () => sound && sound.port.postMessage({ cmd: 'trim' }),
	};

	// QUIT closes the tab, if the browser allows it.
	function gone() {
		window.close();
		setTimeout(() => {
			say('SEE YOU ON THE SLOPES\n\nYou can close this tab now.\nClick, or press Enter, to play again.');
			cover.style.cursor = 'pointer';
			cover.addEventListener('click', () => location.reload());
			document.addEventListener('keydown', (e) => e.key === 'Enter' && location.reload());
		}, 150);
	}

	const missing = Engine.getMissingFeatures({ threads: false });
	if (!window.DecompressionStream) {
		missing.push('DecompressionStream');
	}
	if (missing.length) {
		say('This browser cannot run the game.\nPlease use an up-to-date Chrome, Edge or Firefox.\n\n' + missing.join('\n'));
		return;
	}
	words.textContent = 'LOADING';
	// Options after a # reach the game as they would on a command line: page.html#-- course=kilowatt
	const args = decodeURIComponent(location.hash.slice(1)).split(' ').filter(Boolean);
	new Engine({
		executable: 'game', args, canvas, canvasResizePolicy: 2, focusCanvas: true, fileSizes: SIZES,
		onProgress: (done, all) => { document.getElementById('fill').style.width = (all ? 100 * done / all : 0) + '%'; },
		onExit: gone,
	}).startGame().then(() => { cover.hidden = true; }, (err) => {
		console.error(err);
		say('The game could not start.\n\n' + (err && err.message || err));
	});
}());
