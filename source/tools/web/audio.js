// Plays the sound that the game mixes. Takes the place of Godot's own worklet, and answers to the same messages.
// Without threads the mixing waits for whatever else the game is doing, so this one also
//  - can hold many seconds of sound, mixed ahead before a slope is built (see "hold" in loader.js),
//  - fades out and in, rather than clicks, when it does run dry,
//  - then keeps a little more in hand, up to MOST, and gives that up again bit by bit once all is smooth.
const MOST = 0.25;              // Seconds.
const FREEZE = 0.40;            // A gap longer than this is something loading: keeping more in hand would not help.
const LULL = 1.0;

class GodotProcessor extends AudioWorkletProcessor {
	constructor() {
		super();
		this.running = true;
		this.queue = [];            // Pieces of interleaved sound, oldest first.
		this.at = 0;                // How far into the first one.
		this.held = 0;              // Samples in the queue.
		this.target = 0;            // Samples in the queue or asked for.
		this.base = 0;
		this.ahead = 0;             // Extra ones, mixed ahead.
		this.dry = 0;               // Frames missed in a row.
		this.lowest = Infinity;
		this.since = 0;
		this.last = [];
		this.port.onmessage = (event) => {
			const data = event.data.data;
			switch (event.data.cmd) {
			case 'start_nothreads':
				this.base = this.target = data[0].length;
				this.add(data[0]);
				break;
			case 'chunk': this.add(data); break;
			case 'ahead': this.ahead += data; break;
			case 'trim': this.trim = true; break;
			case 'stop': this.running = false; break;
			}
		};
	}

	add(piece) {
		this.queue.push(piece);
		this.held += piece.length;
	}

	take(count) {
		const out = new Float32Array(count);
		let n = 0;
		while (n < count) {
			const piece = this.queue[0];
			const part = Math.min(count - n, piece.length - this.at);
			out.set(piece.subarray(this.at, this.at + part), n);
			n += part;
			this.at += part;
			if (this.at === piece.length) {
				this.queue.shift();
				this.at = 0;
			}
		}
		this.held -= count;
		return out;
	}

	ask(count) {
		this.port.postMessage({ cmd: 'read', data: count });
	}

	process(inputs, outputs) {
		const output = outputs[0];
		if (!this.running || !this.target) {
			return this.running;
		}
		const channels = output.length;
		const frames = output[0].length;
		const need = channels * frames;
		if (this.held < need) {
			for (let c = 0; c < channels; c++) {
				for (let i = 0; i < frames && !this.dry; i++) {
					output[c][i] = (this.last[c] || 0) * (1 - i / frames);
				}
			}
			this.dry += frames;
			return true;
		}
		let sound = this.take(need);
		if (this.trim) {
			// Drop what was mixed ahead and not needed, and blend over the join.
			this.trim = false;
			const spare = Math.min(this.ahead, Math.floor((this.held - need) / need) * need);
			this.ahead = 0;
			if (spare > 0) {
				this.take(spare - need);
				const next = this.take(need);
				sound = sound.map((v, i) => v + (next[i] - v) * Math.floor(i / channels) / frames);
			}
		}
		for (let c = 0; c < channels; c++) {
			for (let i = 0; i < frames; i++) {
				output[c][i] = sound[i * channels + c] * (this.dry ? i / frames : 1);
			}
			this.last[c] = output[c][frames - 1];
		}
		if (this.dry) {
			const most = Math.floor(MOST * sampleRate / frames) * need;
			const extra = Math.min(Math.ceil(this.dry / frames) * need, most - this.target, this.base);
			if (this.dry < FREEZE * sampleRate && extra > 0) {
				this.target += extra;
				this.ask(extra);
			}
			this.dry = 0;
			this.lowest = Infinity;
			this.since = 0;
		}
		this.lowest = Math.min(this.lowest, this.held);
		this.since += frames;
		if (this.since > LULL * sampleRate) {
			const spare = this.target > this.base && !this.ahead && this.lowest > this.base / 2;
			this.lowest = Infinity;
			this.since = 0;
			if (spare) {
				this.target -= need;
				return true;       // Not asked for again: that much less in hand from now on.
			}
		}
		this.ask(need);
		return true;
	}
}

registerProcessor('godot-processor', GodotProcessor);
