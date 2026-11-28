# Trims a TTS line to its speech, pitches it (rate < 1 = deeper), fades the ends, peaks it at -4 dBFS, 44.1 kHz mono 16-bit.
import sys, wave, numpy as np
src, dst, rate = sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
w = wave.open(src); r = w.getframerate(); d = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
env = np.convolve(np.abs(d), np.ones(441) / 441, 'same'); on = env > env.max() * 0.02
i = max(0, np.argmax(on) - int(0.015 * r)); j = min(len(d), len(d) - np.argmax(on[::-1]) + int(0.06 * r)); d = d[i:j]
if rate != 1.0: d = np.interp(np.arange(0, len(d) - 1, rate), np.arange(len(d)), d)
f = int(0.008 * r); d[:f] *= np.linspace(0, 1, f); f = int(0.04 * r); d[-f:] *= np.linspace(1, 0, f)
d = d / np.abs(d).max() * 10 ** (-4 / 20)
o = wave.open(dst, 'wb'); o.setnchannels(1); o.setsampwidth(2); o.setframerate(r); o.writeframes((d * 32767).astype(np.int16).tobytes())
print(dst.split('/')[-1], round(len(d) / r, 2), 's')
