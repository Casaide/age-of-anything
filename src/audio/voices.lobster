// Creature voices: what a unit says when you pick it or give it an order, and its cry when it dies. One small vocal synth
// (a pulse through the formants of a throat) plus a few animal noisemakers, tuned per creature. This is where the game's
// premise shows in sound: rats squeak, frogs croak, beetles clack. Each creature has takes for select, ack and die.

def contour(f0:float, f1:float, dur:float, cur = 1.0) -> [float]:
    return curve(seconds(dur)) t: f0 + (f1 - f0) * pow(min(1.0, t / dur), cur)

// A voice: a glottal pulse (pitch a contour) through formant resonances. aspirate: seconds of breath before the voice
// comes in (an 'h'); dark: a low-pass in Hz.
def throat(dur:float, pitch:[float], table:[float3], breath = 0.08, width = 0.35, rasp = 0.0, attack = 0.02, release = 0.06, aspirate = 0.0, dark = 0.0) -> [float]:
    let n = seconds(dur)
    var src = pulsec(pitch, width)
    if rasp > 0.0:  // a rough edge: the pulse amplitude flickers (a croak, a growl)
        src = mul(src, map(n) i: 1.0 - rasp * (0.5 + 0.5 * rsin(TAU * 27.0 * i / RATE)))
    if aspirate > 0.0:
        let a = seconds(aspirate)
        src = map(src) x, i: (if i < a: float(i) / a else: 1.0) * x
        src = add([ src, map(noise(n)) y, i: (if i < a: (1.0 - float(i) / a) * 0.9 else: 0.0) * y ])
    src = add([ src, gain(highpass(noise(n), 1500.0), breath) ])
    var out = formants(src, table)
    if dark > 0.0: out = lowpass(out, dark)
    return mul(out, env(n, attack, dur * 0.3, 0.8, release))

// ---- the human voice: a source-filter speech synth (Klatt-style) for short words. A glottal pulse that opens slowly and
// snaps shut, with jitter, shimmer and drift, through five cascaded formant resonators that glide between phonemes.

// A phoneme's target: formants F1..F3 in Hz, and how much of it is voice, aspiration ('h') and frication ('s'), at fc Hz.
class Phone:
    f:float3
    voice:float
    asp:float
    fric:float
    fc:float

def phone(ph:string) -> Phone:
    if length(ph) > 1 and ph[0] == 'h' and ph != "h":  // an 'h' before a vowel: that vowel's shape, breathed
        let v = phone(substring(ph, 1, length(ph) - 1))
        return Phone { v.f, 0.0, 1.0, 0.0, 0.0 }
    return switch ph:
        case "a": Phone { float3 { 730.0, 1090.0, 2440.0 }, 1.0, 0.0, 0.0, 0.0 }   // father
        case "ae": Phone { float3 { 660.0, 1720.0, 2410.0 }, 1.0, 0.0, 0.0, 0.0 }  // cat
        case "uh": Phone { float3 { 640.0, 1190.0, 2390.0 }, 1.0, 0.0, 0.0, 0.0 }  // cut
        case "e": Phone { float3 { 530.0, 1840.0, 2480.0 }, 1.0, 0.0, 0.0, 0.0 }   // bed
        case "i": Phone { float3 { 280.0, 2250.0, 2890.0 }, 1.0, 0.0, 0.0, 0.0 }   // see
        case "I": Phone { float3 { 400.0, 1920.0, 2560.0 }, 1.0, 0.0, 0.0, 0.0 }   // sit
        case "o": Phone { float3 { 500.0, 870.0, 2350.0 }, 1.0, 0.0, 0.0, 0.0 }    // go
        case "O": Phone { float3 { 590.0, 880.0, 2540.0 }, 1.0, 0.0, 0.0, 0.0 }    // saw
        case "u": Phone { float3 { 310.0, 870.0, 2250.0 }, 1.0, 0.0, 0.0, 0.0 }    // boot
        case "U": Phone { float3 { 450.0, 1030.0, 2380.0 }, 1.0, 0.0, 0.0, 0.0 }   // put
        case "er": Phone { float3 { 480.0, 1350.0, 1700.0 }, 1.0, 0.0, 0.0, 0.0 }  // her
        case "y": Phone { float3 { 260.0, 2250.0, 3000.0 }, 0.75, 0.0, 0.0, 0.0 }
        case "w": Phone { float3 { 290.0, 650.0, 2200.0 }, 0.75, 0.0, 0.0, 0.0 }
        case "r": Phone { float3 { 330.0, 1150.0, 1450.0 }, 0.8, 0.0, 0.0, 0.0 }
        case "m": Phone { float3 { 260.0, 1100.0, 2300.0 }, 0.3, 0.0, 0.0, 0.0 }
        case "n": Phone { float3 { 260.0, 1500.0, 2500.0 }, 0.3, 0.0, 0.0, 0.0 }
        case "s": Phone { float3 { 320.0, 1800.0, 2600.0 }, 0.0, 0.0, 1.0, 6200.0 }
        case "t": Phone { float3 { 320.0, 1750.0, 2600.0 }, 0.0, 0.3, 0.7, 4200.0 }  // a released 't'
        case "_p": Phone { float3 { 250.0, 850.0, 2200.0 }, 0.0, 0.0, 0.0, 0.0 }     // lips shut, no release
        case "_t": Phone { float3 { 320.0, 1750.0, 2600.0 }, 0.0, 0.0, 0.0, 0.0 }    // tongue up, no release
        default: Phone { float3 { 600.0, 1200.0, 2400.0 }, 0.0, 1.0, 0.0, 0.0 }       // "h": a plain breath

// A point in a word: at t seconds it reaches this phoneme, pitch (times the speaker's), loudness, effort (0 a murmur, 1 a
// shout: a pressed throat, a raised F1) and creak (the voice breaking: uneven, halting periods).
class Key:
    t:float
    ph:string
    pitch:float
    loud:float
    effort:float
    creak:float

def K(t:float, ph:string, pitch:float, loud = 1.0, effort = 0.5, creak = 0.0) -> Key: return Key { t, ph, pitch, loud, effort, creak }

// A man's voice: speaking pitch in Hz, tract scale (a shorter tract raises every formant), breathiness.




class Speaker:
    f0:float
    tract:float
    breath:float

let speakers = [ Speaker { 112.0, 1.0, 0.05 }, Speaker { 132.0, 1.05, 0.08 }, Speaker { 98.0, 0.95, 0.04 } ]

def smooth01(x:float) -> float:
    let c = clamp(x, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)

// A second-order resonator (Klatt), unity gain at DC; frequency and bandwidth per sample.
def resonate(buf:[float], f:[float], bw:[float]) -> [float]:
    var y1 = 0.0
    var y2 = 0.0
    return map(buf) x, i:
        let r = exp(-PI * bw[i] / RATE)
        let b = 2.0 * r * rcos(TAU * f[i] / RATE)
        let c = -r * r
        let y = (1.0 - b - c) * x + b * y1 + c * y2
        y2 = y1
        y1 = y
        y

// Slow random wander, -1..1, about `hz` times a second.
def wander(n:int, hz:float) -> [float]: return normalize(lowpass(lowpass(noise(n), hz), hz), 0.0)

// Says the keys: pitch (Hz times base), formants, voicing and noise all glide from key to key.
def speak(keys:[Key], who:Speaker, base:float) -> [float]:
    let last = keys[keys.length - 1]
    let n = seconds(last.t + 0.02)
    let phones = map(keys) k: phone(k.ph)
    let f0 = zeros(n)
    let f1 = zeros(n)
    let f2 = zeros(n)
    let f3 = zeros(n)
    let voice = zeros(n)
    let asp = zeros(n)
    let fric = zeros(n)
    let fc = zeros(n)
    let effort = zeros(n)
    let creak = zeros(n)
    var k = 0
    let drift = wander(n, 3.0)
    for(n) i:
        let t = float(i) / RATE
        while k < keys.length - 2 and t >= keys[k + 1].t: k++
        let a = keys[k]
        let b = keys[k + 1]
        let s = smooth01((t - a.t) / max(0.001, b.t - a.t))
        let pa = phones[k]
        let pb = phones[k + 1]
        effort[i] = lerp(a.effort, b.effort, s)
        creak[i] = lerp(a.creak, b.creak, s)
        let la = a.loud
        let lb = b.loud
        f0[i] = base * lerp(a.pitch, b.pitch, s) * (1.0 + 0.02 * drift[i] + 0.004 * rsin(TAU * 5.3 * t))
        let raise = 1.0 + 0.12 * effort[i]  // a shout opens the jaw: F1 up
        f1[i] = lerp(pa.f.x, pb.f.x, s) * who.tract * raise
        f2[i] = lerp(pa.f.y, pb.f.y, s) * who.tract
        f3[i] = lerp(pa.f.z, pb.f.z, s) * who.tract
        voice[i] = lerp(pa.voice * la, pb.voice * lb, s)
        asp[i] = lerp(pa.asp * la, pb.asp * lb, s)
        fric[i] = lerp(pa.fric * la, pb.fric * lb, s)
        fc[i] = max(1000.0, lerp(if pa.fc > 0.0: pa.fc else: pb.fc, if pb.fc > 0.0: pb.fc else: pa.fc, s))
    // the glottis: Rosenberg flow (opens over tp, snaps shut over tn), differentiated for the lips
    var ph = 0.0
    var prev = 0.0
    var amp = 1.0
    var stretch = 1.0
    var odd = false
    let hiss = noise(n)
    let src = map(n) i:
        ph += f0[i] / stretch / RATE
        if ph >= 1.0:
            ph -= 1.0
            let c = creak[i]
            stretch = 1.0 + j(-0.012, 0.012) + c * j(0.0, 0.6)
            odd = not odd
            amp = (1.0 + j(-0.07, 0.07)) * (if odd: 1.0 - 0.6 * c else: 1.0)
        let e = effort[i]
        let open = 0.62 - 0.22 * e
        let tp = open * 0.7
        let tn = open - tp
        let g = if ph < tp: 0.5 - 0.5 * rcos(PI * ph / tp) elif ph < open: rcos(0.5 * PI * (ph - tp) / tn) else: 0.0
        let d = (g - prev) * RATE / (f0[i] * 6.0)
        prev = g
        let breath = hiss[i] * (who.breath + 0.12 * g) * (1.2 - e)
        voice[i] * amp * (d + breath) + asp[i] * hiss[i] * 0.35
    // the tract: F1..F3 in cascade, the higher resonances (and the air) beside it, from the same source
    let bright = add([ src, gain(highpass(src, 1500.0), 1.5) ])  // a real closure is sharper than Rosenberg's: lift the top
    var out = resonate(bright, f1, map(n) i: 70.0 + 30.0 * effort[i])
    out = resonate(out, f2, map(n): 95.0)
    out = resonate(out, f3, map(n): 150.0)
    let top = add([ bandpass(src, 3400.0 * who.tract, 4.0), bandpass(src, 4300.0 * who.tract, 3.0), gain(highpass(src, 5000.0), 0.3) ])
    out = highpass(add([ out, gain(top, 0.15 * peak(out) / max(0.0001, peak(top))) ]), 90.0)
    // frication (an 's', a 't' burst), beside the tract
    let s = mul(bandpassc(highpass(noise(n), 1500.0), fc, 2.2), fric)
    out = add([ out, gain(s, 0.25 * peak(out) / max(0.05, peak(s))) ])
    return out

// The man at this take, in turn, so neighbouring takes differ.
let human_turn = [ 0, 0, 0 ]  // select, ack, die

def human_keys(kind:string, n:int, w:float) -> [Key]:
    if kind == "select":
        switch n % 4:
            case 0: return [ K(0.0, "m", 1.0, 0.0, 0.3), K(0.04 * w, "m", 1.0, 0.9, 0.3), K(0.2 * w, "m", 1.3, 0.9, 0.3),
                      K(0.27 * w, "m", 1.35, 0.0, 0.3) ]                                                                                // "hm?"
            case 1: return [ K(0.0, "y", 1.1, 0.0, 0.35), K(0.03, "y", 1.1, 0.8, 0.35), K(0.1 * w, "e", 1.05, 1.0, 0.4),
                      K(0.2 * w, "e", 1.3, 1.0, 0.4), K(0.25 * w, "s", 1.35, 0.9, 0.3), K(0.38 * w, "s", 1.35, 0.0, 0.3) ]   // "yes?"
            case 2: return [ K(0.0, "ha", 1.0, 0.0, 0.35), K(0.03, "ha", 1.0, 0.4, 0.35), K(0.08 * w, "a", 1.0, 1.0, 0.4),
                      K(0.16 * w, "a", 1.1, 1.0, 0.4), K(0.27 * w, "I", 1.4, 0.9, 0.4), K(0.33 * w, "I", 1.45, 0.0, 0.3) ]  // "aye?"
            default: return [ K(0.0, "y", 1.05, 0.0, 0.35), K(0.03, "y", 1.05, 0.8, 0.35), K(0.11 * w, "e", 1.0, 1.0, 0.4),
                       K(0.24 * w, "ae", 1.3, 1.0, 0.4), K(0.32 * w, "uh", 1.35, 0.0, 0.3) ]                                      // "yeah?"
    elif kind == "ack":
        switch n % 5:
            case 0: return [ K(0.0, "hU", 1.55, 0.0, 0.7), K(0.04, "hU", 1.55, 0.7, 0.7), K(0.09 * w, "U", 1.6, 1.0, 0.75),
                      K(0.17 * w, "U", 1.45, 1.0, 0.7), K(0.21 * w, "_p", 1.35, 0.0, 0.6) ]                                    // "hup!"
            case 1: return [ K(0.0, "a", 1.5, 0.0, 0.7), K(0.02, "a", 1.55, 1.0, 0.75), K(0.13 * w, "a", 1.5, 1.0, 0.75),
                      K(0.27 * w, "I", 1.2, 0.8, 0.6), K(0.33 * w, "I", 1.1, 0.0, 0.5) ]                                       // "aye!"
            case 2: return [ K(0.0, "hi", 1.6, 0.0, 0.8), K(0.04, "hi", 1.6, 0.6, 0.8), K(0.08 * w, "y", 1.7, 0.9, 0.85),
                      K(0.14 * w, "a", 1.75, 1.0, 0.9), K(0.26 * w, "a", 1.4, 1.0, 0.8), K(0.33 * w, "a", 1.25, 0.0, 0.6) ] // "hyah!"
            case 3: return [ K(0.0, "ho", 1.5, 0.0, 0.7), K(0.04, "ho", 1.5, 0.6, 0.7), K(0.09 * w, "o", 1.55, 1.0, 0.75),
                      K(0.22 * w, "U", 1.3, 0.9, 0.65), K(0.3 * w, "u", 1.2, 0.0, 0.5) ]                                       // "ho!"
            default: return [ K(0.0, "r", 1.45, 0.0, 0.65), K(0.03, "r", 1.45, 0.8, 0.65), K(0.1 * w, "a", 1.55, 1.0, 0.75),
                       K(0.2 * w, "I", 1.35, 0.9, 0.7), K(0.24 * w, "_t", 1.3, 0.0, 0.6), K(0.27 * w, "_t", 1.3, 0.0, 0.6),
                       K(0.275 * w, "t", 1.3, 0.8, 0.6), K(0.31 * w, "t", 1.3, 0.0, 0.6) ]                                     // "right!"
    switch n % 4:
        case 0: return [ K(0.0, "ha", 1.8, 0.0, 0.9), K(0.03, "ha", 1.8, 0.7, 0.9), K(0.07, "a", 2.0, 1.0, 1.0, 0.1),
                  K(0.4 * w, "a", 1.6, 0.9, 0.9, 0.2), K(0.62 * w, "uh", 1.0, 0.6, 0.5, 0.8), K(0.7 * w, "ha", 0.9, 0.3, 0.2),
                  K(0.85 * w, "ha", 0.9, 0.0, 0.1) ]                                                                          // "aaagh..."
        case 1: return [ K(0.0, "uh", 1.4, 0.0, 0.8, 0.3), K(0.02, "uh", 1.4, 1.0, 0.8, 0.3), K(0.1, "uh", 1.2, 0.8, 0.7, 0.4),
                  K(0.13, "uh", 1.2, 0.0, 0.6), K(0.2, "a", 1.9, 0.0, 0.9), K(0.23, "a", 1.95, 1.0, 1.0, 0.15),
                  K(0.55 * w, "a", 1.4, 0.8, 0.8, 0.3), K(0.75 * w, "uh", 0.9, 0.4, 0.4, 0.9), K(0.82 * w, "uh", 0.85, 0.0, 0.3, 0.9) ] // "ugh, aah..."
        case 2: return [ K(0.0, "O", 1.9, 0.0, 0.9), K(0.025, "O", 1.95, 1.0, 1.0, 0.1), K(0.3 * w, "O", 1.7, 1.0, 0.9, 0.2),
                  K(0.55 * w, "U", 1.2, 0.7, 0.7, 0.6), K(0.66 * w, "U", 0.9, 0.0, 0.4, 0.9), K(0.72 * w, "hU", 0.9, 0.25, 0.2),
                  K(0.86 * w, "hU", 0.9, 0.0, 0.1) ]                                                                          // "ohhh..."
        default: return [ K(0.0, "a", 1.6, 0.0, 1.0, 0.5), K(0.02, "a", 1.7, 1.0, 1.0, 0.5), K(0.25 * w, "a", 1.8, 1.0, 1.0, 0.35),
                   K(0.45 * w, "er", 1.3, 0.8, 0.8, 0.5), K(0.6 * w, "er", 0.9, 0.0, 0.5, 0.9) ]                              // "aargh"

// What a man says: picked ("hm?", "yes?", "aye?", "yeah?"), ordered ("hup!", "aye!", "hyah!", "ho!", "right!"), dying (a
// strained cry that breaks into creak and a last breath). deep lowers the pitch (a centaur).
def human(kind:string, deep = 1.0) -> [float]:
    let ix = if kind == "select": 0 elif kind == "ack": 1 else: 2
    let n = human_turn[ix]
    human_turn[ix] = n + 1
    let who = speakers[n % speakers.length]
    let base = who.f0 * deep * j(0.97, 1.03)
    let w = j(0.95, 1.05)  // a little faster or slower
    return reverb(soft_clip(normalize(speak(human_keys(kind, n, w), who, base), -3.0), 1.2), 0.15, 0.1)

// A human voice, deeper, with a hoof stamping under the order.
def centaur(kind:string) -> [float]:
    let v = human(kind, 0.8)
    if kind != "ack": return v
    let hoof = sinec(curve(seconds(0.12)) t: 70.0 + 60.0 * exp(-t * 30.0))
    let stamp = add([ mul(hoof, decay(seconds(0.12), 35.0)), gain(mul(lowpass(noise(seconds(0.06)), 600.0), decay(seconds(0.06), 80.0)), 0.5) ])
    return add([ v, delay_start(gain(stamp, 0.7), 0.02) ])

// A croak: a low raspy pulse, lips-closed formants; the cry is a long falling 'wraak'.
def frog(kind:string) -> [float]:
    let table = [ p3(340.0, 6.0, 1.0), p3(1000.0, 8.0, 0.3), p3(2100.0, 10.0, 0.06) ]
    if kind == "select": return throat(0.14, contour(95.0, 72.0, 0.14), table, 0.03, 0.3, 0.8, 0.01, 0.04, 0.0, 1800.0)
    if kind == "ack":
        let out = []::float
        for(1 + randbelow(2)) k:
            mix_into(out, throat(0.17, contour(82.0 * j(0.9, 1.1), 62.0, 0.17), table, 0.03, 0.3, 0.9, 0.01, 0.05, 0.0, 1800.0), seconds(k * 0.2))
        return out
    return throat(0.5, contour(110.0, 50.0, 0.5, 0.6), table, 0.05, 0.3, 0.7, 0.01, 0.1, 0.0, 1800.0)

// A squeak: a high tone with a quick wobble; the cry is a long squeal.
def squeak(dur:float, f0:float, f1:float, wob:float) -> [float]:
    let n = seconds(dur)
    let tone = sinec(curve(n) t: (f0 + (f1 - f0) * t / dur) * (1.0 + 0.04 * rsin(TAU * wob * t)))
    let over = gain(sinec(curve(n) t: 2.0 * (f0 + (f1 - f0) * t / dur)), 0.25)
    return mul(add([ tone, over ]), env(n, 0.008, dur * 0.3, 0.7, dur * 0.3))

def rat(kind:string) -> [float]:
    if kind == "select": return squeak(0.09, 3200.0 * j(0.9, 1.1), 3600.0, 40.0)
    if kind == "ack":
        let a = squeak(0.08, 2900.0 * j(0.9, 1.1), 3700.0, 35.0)
        return add([ a, delay_start(squeak(0.1, 3400.0, 2600.0, 30.0), 0.1) ])
    return squeak(0.45, 3300.0, 1900.0, 22.0)

// Clacks of the jaws and a buzz of the wing cases.
def clacks(count:int, gap:float, pitch:float) -> [float]:
    let out = []::float
    for(count) k:
        let c = mul(bandpass(noise(seconds(0.012)), pitch * j(0.9, 1.1), 1.5, 2.0), decay(seconds(0.012), 400.0, 0.0005))
        mix_into(out, c, seconds(k * gap * j(0.85, 1.15)))
    return out

def buzz(dur:float, f:float) -> [float]:
    let n = seconds(dur)
    let src = mul(pulse(n, f, 0.2), map(n) i: 0.6 + 0.4 * rsin(TAU * 61.0 * i / RATE))
    return mul(bandpass(src, 900.0, 1.2, 2.0), env(n, 0.02, dur * 0.4, 0.6, 0.06))

def beetle(kind:string) -> [float]:
    if kind == "select": return clacks(2, 0.06, 2400.0)
    if kind == "ack": return add([ clacks(3, 0.05, 2200.0), delay_start(gain(buzz(0.14, 165.0), 0.6), 0.12) ])
    return add([ gain(buzz(0.45, 140.0), 0.8), clacks(5, 0.07, 1800.0) ])

// A chitter: a fast ripple of high clicks, and a hiss when it dies.
def chitter(dur:float, rate:float, f:float) -> [float]:
    let n = seconds(dur)
    let out = zeros(n)
    var at = 0.0
    while at < dur:
        let c = mul(bandpass(noise(seconds(0.006)), f * (1.0 + 0.3 * at / dur), 2.0, 2.5), decay(seconds(0.006), 700.0, 0.0003))
        mix_into(out, c, seconds(at))
        at += (1.0 / rate) * j(0.8, 1.2)
    return mul(out, env(n, 0.01, dur * 0.4, 0.7, 0.03))

def spider(kind:string) -> [float]:
    if kind == "select": return chitter(0.12, 45.0, 4200.0)
    if kind == "ack": return chitter(0.2, 38.0, 3800.0)
    let hiss = mul(bandpass(noise(seconds(0.5)), 5000.0, 0.7, 1.5), env(seconds(0.5), 0.03, 0.2, 0.5, 0.2))
    return add([ chitter(0.3, 30.0, 3000.0), gain(hiss, 0.5) ])

// A whinny (a glide down with a shake) for orders; a snort when picked; a scream when it dies.
def whinny(dur:float, f0:float, f1:float) -> [float]:
    let pitch = curve(seconds(dur)) t: (f0 + (f1 - f0) * pow(t / dur, 0.7)) * (1.0 + 0.05 * rsin(TAU * 13.0 * t))
    return throat(dur, pitch, [ p3(650.0, 6.0, 1.0), p3(1700.0, 8.0, 0.5), p3(2600.0, 9.0, 0.2) ], 0.1, 0.5, 0.0, 0.03, 0.08)

def pony(kind:string) -> [float]:
    if kind == "select":
        let n = seconds(0.18)
        let flutter = map(n) i: 0.5 + 0.5 * rsin(TAU * 26.0 * i / RATE)
        return gain(mul(mul(lowpass(noise(n), 1800.0), flutter), env(n, 0.01, 0.18 * 0.4, 0.5, 0.05)), 1.3)
    if kind == "ack": return whinny(0.32, 800.0 * j(0.92, 1.08), 420.0)
    return whinny(0.6, 950.0, 300.0)

// A soft chirruping purr.
def chirp(f0:float, f1:float, dur:float) -> [float]:
    let n = seconds(dur)
    return mul(add([ sinec(contour(f0, f1, dur)), gain(sinec(contour(f0 * 2.0, f1 * 2.0, dur)), 0.3) ]), env(n, 0.01, dur * 0.4, 0.5, 0.02))

def purr(dur:float, f:float) -> [float]:
    let n = seconds(dur)
    return gain(mul(bandpass(pulse(n, f, 0.15), 700.0, 1.0, 2.0), env(n, 0.03, dur * 0.4, 0.6, 0.05)), 0.8)

def capybara(kind:string) -> [float]:
    if kind == "select": return chirp(1500.0 * j(0.95, 1.05), 2100.0, 0.08)
    if kind == "ack":
        let out = []::float
        for(2 + randbelow(2)) k: mix_into(out, chirp(1400.0 * j(0.95, 1.05), 1900.0, 0.07), seconds(k * 0.1))
        return add([ out, gain(purr(0.25, 24.0), 0.5) ])
    return add([ chirp(2000.0, 900.0, 0.4), delay_start(purr(0.3, 18.0), 0.1) ])

def huff(dur:float) -> [float]:
    let n = seconds(dur)
    return mul(bandpass(noise(n), 600.0, 0.8, 1.5), env(n, 0.015, dur * 0.3, 0.5, dur * 0.4))

// A bear: a deep chesty 'hrrm' through a big throat (low, rough, dark), a huff of breath when picked, and a long falling
// roar when it dies. Dignified, not snarling: the clever ones.
def bear(kind:string) -> [float]:
    let table = [ p3(420.0, 7.0, 1.0), p3(820.0, 9.0, 0.45), p3(2200.0, 10.0, 0.08) ]  // a round, closed 'o' in a big throat
    let b = j(0.93, 1.07)
    if kind == "select":  // a huff, then a short rising 'hm?'
        return add([ gain(huff(0.12), 0.7), delay_start(throat(0.2, contour(88.0 * b, 104.0 * b, 0.2), table, 0.06, 0.32, 0.35, 0.02, 0.06, 0.0, 1600.0), 0.07) ])
    if kind == "ack":  // 'hrrm-hm': one or two low grunts, falling
        let out = []::float
        for(1 + randbelow(2)) k:
            mix_into(out, throat(0.2, contour(96.0 * b * j(0.95, 1.05), 74.0 * b, 0.2), table, 0.05, 0.32, 0.55, 0.015, 0.06, if k == 0: 0.03 else: 0.0, 1500.0), seconds(k * 0.22))
        return out
    let roar = throat(0.7, contour(150.0 * b, 58.0, 0.7, 0.6), [ p3(560.0, 6.0, 1.0), p3(1050.0, 8.0, 0.5), p3(2300.0, 10.0, 0.12) ], 0.12, 0.4, 0.6, 0.03, 0.15, 0.04, 2200.0)
    return add([ roar, delay_start(gain(huff(0.3), 0.5), 0.55) ])

// Sharp little 'tsip' chips over the low hum of its wings.
def chip(f0:float, f1:float, dur:float) -> [float]:
    let n = seconds(dur)
    return mul(add([ sinec(contour(f0, f1, dur)), gain(sinec(contour(f0 * 1.5, f1 * 1.5, dur)), 0.2) ]), env(n, 0.003, dur * 0.5, 0.3, 0.01))

def hum(dur:float, f:float) -> [float]:
    let n = seconds(dur)
    let wob = curve(n) t: f * (1.0 + 0.04 * rsin(TAU * 7.0 * t))
    return gain(mul(lowpass(pulsec(wob, 0.4), 900.0), env(n, 0.04, dur * 0.4, 0.7, 0.08)), 0.7)

def hummingbird(kind:string) -> [float]:
    let f = 4200.0 * j(0.94, 1.06)
    if kind == "select": return add([ gain(hum(0.22, 62.0), 0.6), chip(f, f * 1.25, 0.05) ])
    if kind == "ack":
        let out = gain(hum(0.32, 66.0), 0.6)
        for(2 + randbelow(2)) k: mix_into(out, chip(f * j(0.95, 1.05), f * 1.3, 0.04), seconds(0.03 + k * 0.07))
        return out
    let out = gain(hum(0.5, 70.0), 0.5)  // the hum winds down under a falling squeak
    mix_into(out, chip(f * 1.1, f * 0.55, 0.28), 0)
    return out

let creatures = [ "frog", "rat", "human", "spider", "beetle", "pony", "centaur", "capybara", "hummingbird", "bear" ]
let voice_kinds = [ "select", "ack", "die" ]
let voice_takes = [ 4, 5, 4 ]

def voice_take(creature:string, kind:string) -> [float]:
    return switch creature:
        case "frog": frog(kind)
        case "rat": rat(kind)
        case "human": human(kind)
        case "spider": spider(kind)
        case "beetle": beetle(kind)
        case "pony": pony(kind)
        case "centaur": centaur(kind)
        case "capybara": capybara(kind)
        case "hummingbird": hummingbird(kind)
        default: bear(kind)
