// One voice saying lines to WAVs (44.1 kHz mono 16-bit), via QVAC's Supertonic engine. See render.sh.
//   bare say.js <model dir under models/> <voice M1..M5> <speed> <out dir> <name>=<text>...
const path = require('bare-path')
const fs = require('bare-fs')
const ONNXTTS = require('@qvac/tts-onnx')
// usage: bare say.js <voice> <speed> <outdir> <name>=<text> ...
const [mdl, voice, speed, out, ...lines] = Bare.argv.slice(2)
function wav (file, s) {
  const b = Buffer.alloc(44 + s.length * 2)
  b.write('RIFF', 0); b.writeUInt32LE(36 + s.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16)
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(44100, 24); b.writeUInt32LE(88200, 28)
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(s.length * 2, 40)
  s.forEach((v, i) => b.writeInt16LE(Math.max(-32768, Math.min(32767, v)), 44 + i * 2)); fs.writeFileSync(file, b)
}
async function main () {
  const model = new ONNXTTS({ files: { modelDir: path.join(__dirname, 'models', mdl) }, engine: 'supertonic', voiceName: voice, speed: Number(speed), numInferenceSteps: 10, config: { language: 'en' } })
  await model.load()
  for (const l of lines) {
    const [name, text] = l.split('=')
    const r = await model.run({ input: text, type: 'text' })
    let s = []
    await r.onUpdate(d => { if (d && d.outputArray) s = s.concat(Array.from(d.outputArray)) }).await()
    wav(path.join(out, name + '.wav'), s)
  }
  await model.unload()
}
main()
