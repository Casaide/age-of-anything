# Renders voice lines with a local neural TTS: QVAC's @qvac/tts-onnx running Supertone's Supertonic 3 (OpenRAIL-M; the
# output is ours), men's voices M1..M5. Each line is said a few times and the take that runs together best is kept (the
# model sometimes leaves a long gap between words or drops one); then it's trimmed, pitched, faded and peaked at -4 dBFS.
# A diffusion model isn't deterministic, so the WAVs are committed and this only re-runs to change the lines.
# Needs bare (npm i -g bare), npm, numpy and ~250 MB of model (fetched into models/).
#   python3 tools/voices/render.py [lines file (default lines.txt)] [out dir (default assets/audio/voice)] [only this set]
import os, subprocess, sys, wave, numpy as np
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
MODEL = 'supertonic-3'
TRIES = 4
RATE = 44100


def fetch_model():
    if not os.path.isdir(os.path.join(HERE, 'node_modules')):
        subprocess.run(['npm', 'install', '--no-audit', '--no-fund'], cwd=HERE, check=True)
    base = f'https://huggingface.co/Supertone/{MODEL}/resolve/main/'
    files = [f'onnx/{f}' for f in ['duration_predictor.onnx', 'text_encoder.onnx', 'tts.json', 'unicode_indexer.json', 'vector_estimator.onnx', 'vocoder.onnx']]
    files += [f'voice_styles/M{k}.json' for k in range(1, 6)]
    for f in files:
        dst = os.path.join(HERE, 'models', MODEL, f)
        if not os.path.exists(dst):
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            subprocess.run(['curl', '-sfL', '-o', dst, base + f], check=True)


def read(path):
    w = wave.open(path)
    return np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768


def spans(d):
    """The voiced stretches (start, end) in samples."""
    e = np.sqrt(np.convolve(d ** 2, np.ones(882) / 882, 'same'))
    on = e > e.max() * 0.04
    b = [0] + list(np.flatnonzero(np.diff(on.astype(int))) + 1) + [len(on)]
    return [(b[i], b[i + 1]) for i in range(len(b) - 1) if on[b[i]]]


def score(d):
    """Lower is better: the longest gap inside the line (a split word), and a little for a short (dropped) line."""
    s = spans(d)
    gap = max([s[i + 1][0] - s[i][1] for i in range(len(s) - 1)], default=0) / RATE
    voiced = sum(b - a for a, b in s) / RATE
    return gap - 0.3 * voiced


def finish(d, pitch):
    s = spans(d)
    i = max(0, s[0][0] - int(0.015 * RATE))
    j = min(len(d), s[-1][1] + int(0.06 * RATE))
    d = d[i:j]
    if pitch != 1.0:
        d = np.interp(np.arange(0, len(d) - 1, pitch), np.arange(len(d)), d)
    f = int(0.008 * RATE)
    d[:f] *= np.linspace(0, 1, f)
    f = int(0.04 * RATE)
    d[-f:] *= np.linspace(1, 0, f)
    return d / np.abs(d).max() * 10 ** (-4 / 20)


def write(path, d):
    o = wave.open(path, 'wb')
    o.setnchannels(1)
    o.setsampwidth(2)
    o.setframerate(RATE)
    o.writeframes((d * 32767).astype(np.int16).tobytes())


def main():
    lines_file = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'lines.txt')
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, '..', '..', 'assets', 'audio', 'voice')
    only = sys.argv[3] if len(sys.argv) > 3 else ''
    lines, takes = [], {}
    for raw in open(lines_file):
        raw = raw.strip()
        if not raw or raw.startswith('#'):
            continue
        vset, kind, speaker, pitch, text = raw.split(None, 4)
        takes[(vset, kind)] = takes.get((vset, kind), 0) + 1
        if not only or only == vset:
            lines.append((vset, kind, takes[(vset, kind)], speaker, float(pitch), text))
    fetch_model()
    tmp = os.path.join(HERE, 'raw')
    os.makedirs(tmp, exist_ok=True)
    by_speaker = {}
    for l in lines:
        by_speaker.setdefault(l[3], []).append(l)

    def say(speaker):
        args = [f'{l[0]}_{l[1]}_{l[2]}_{t}={l[5]}' for l in by_speaker[speaker] for t in range(TRIES)]
        wavs = [os.path.join(tmp, a.split('=')[0] + '.wav') for a in args]
        for attempt in range(3):  # the addon now and then crashes on the way out; it's fine to say the lines again
            subprocess.run(['bare', 'say.js', MODEL, speaker, '1.0', tmp] + args, cwd=HERE, capture_output=True)
            if all(os.path.exists(w) for w in wavs):
                return
        raise RuntimeError(f'{speaker}: the TTS failed three times')

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(say, by_speaker))
    os.makedirs(out, exist_ok=True)
    for vset, kind, n, speaker, pitch, text in lines:
        tries = [read(os.path.join(tmp, f'{vset}_{kind}_{n}_{t}.wav')) for t in range(TRIES)]
        best = min(tries, key=score)
        write(os.path.join(out, f'{vset}_{kind}_{n}.wav'), finish(best, pitch))
        print(f'{vset}_{kind}_{n}  {text}  (gap {max(0, score(best) + 0.3 * sum(b - a for a, b in spans(best)) / RATE):.2f} s)')


main()
