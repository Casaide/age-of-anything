#!/bin/sh
# Renders the human and centaur voices (assets/audio/voice/{human,centaur}_<kind>_<take>.wav) with a local neural TTS:
# QVAC's @qvac/tts-onnx running Supertone's Supertonic 2 (OpenRAIL-M; the output is ours), five men's voices M1..M5.
# Needs bare (npm i -g bare), node/npm, python3 with numpy, and ~250 MB of model. Not deterministic (it's a diffusion
# model), so the WAVs are committed and this is only re-run to change the lines.
#   tools/voices/render.sh
set -e
cd "$(dirname "$0")"
[ -d node_modules ] || npm install --no-audit --no-fund
M=models/supertonic-2
B=https://huggingface.co/Supertone/supertonic-2/resolve/main
for f in onnx/duration_predictor.onnx onnx/text_encoder.onnx onnx/tts.json onnx/unicode_indexer.json onnx/vector_estimator.onnx \
	onnx/vocoder.onnx voice_styles/M1.json voice_styles/M2.json voice_styles/M3.json voice_styles/M4.json voice_styles/M5.json; do
	[ -f "$M/$f" ] || { mkdir -p "$(dirname "$M/$f")"; curl -sfL -o "$M/$f" "$B/$f"; }
done
mkdir -p raw
bare say.js supertonic-2 M1 1.05 raw "M1_yes=Yes?" "M1_aye=Aye!" "M1_ugh=Ugh!" "M1_argh=Aaargh!" &
bare say.js supertonic-2 M2 1.05 raw "M2_mylord=My lord?" "M2_onmyway=On my way." "M2_argh=Aaargh!" "M2_no=Nooo!" &
bare say.js supertonic-2 M3 1.05 raw "M3_ready=Ready." "M3_rightaway=Right away!" "M3_ahh=Ahhh!" &
bare say.js supertonic-2 M4 1.05 raw "M4_orders=Orders?" "M4_moveout=Move out!" "M4_argh=Argh!" &
bare say.js supertonic-2 M5 1.05 raw "M5_atonce=At once!" "M5_yes=Yes, sir?" "M5_aye=Aye, aye!" "M5_ugh=Ugh..." &
wait
V=../../assets/audio/voice
# put <creature> <kind> <rate: under 1 is deeper> <raw line per take...>
put() {
	who=$1; kind=$2; rate=$3; shift 3; n=1
	for x in "$@"; do python3 finish.py "raw/$x.wav" "$V/${who}_${kind}_$n.wav" "$rate"; n=$((n + 1)); done
}
put human select 1.0 M1_yes M2_mylord M3_ready M4_orders
put human ack 1.0 M1_aye M5_atonce M2_onmyway M3_rightaway M4_moveout
put human die 1.0 M2_argh M1_ugh M3_ahh M4_argh
put centaur select 0.86 M5_yes M2_mylord M4_orders M3_ready
put centaur ack 0.86 M5_aye M4_moveout M5_atonce M1_aye M3_rightaway
put centaur die 0.86 M2_no M5_ugh M1_argh M4_argh
