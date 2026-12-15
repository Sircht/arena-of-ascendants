#!/usr/bin/env python3
"""Gera o tema épico original de login/hub do Arena of Ascendants.

Sem sample e sem melodia de referência: síntese aditiva própria, cordas graves,
coro, trompas, tambores de guerra e sino. Lê data/musica_epica.json e escreve
WAVs temporários; o ffmpeg converte para os OGG modulares do jogo.
"""
import json, math, os, subprocess, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG = json.load(open(os.path.join(ROOT, "data/musica_epica.json"), encoding="utf-8"))
SR = 44100
BPM = float(CFG["bpm"]); BEAT = 60.0 / BPM; BAR = BEAT * 4
BARS = int(CFG["compassos"]); DUR = BAR * BARS; N = int(SR * DUR)
rng = np.random.default_rng(20261215)
stems = {k: np.zeros((N, 2), dtype=np.float64) for k in
         ["cordas", "coro", "trompas", "tambores", "sino", "baixo"]}
cache = {}

def freq(midi): return 440.0 * 2 ** ((midi - 69) / 12)

def envelope(n, attack, release, sustain=1.0):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(attack, 0.001))
    rel = np.clip((n / SR - t) / max(release, 0.001), 0, 1)
    return (e * np.minimum(1.0, rel * 1.5) * sustain).astype(np.float64)

def tone(midi, dur, kind):
    key = (midi, round(dur, 3), kind)
    if key in cache: return cache[key]
    n = int(SR * dur); t = np.arange(n) / SR; f = freq(midi)
    if kind == "cordas":
        voices = [(-7, .55), (0, 1.0), (6, .55)]; harm = [(1,1),(2,.55),(3,.34),(4,.20),(5,.12),(6,.07),(8,.035)]
        vib, atk, rel = .004, .16, .35
    elif kind == "coro":
        voices = [(-11,.5),(-4,.8),(3,.8),(10,.5)]; harm = [(1,1),(2,.72),(3,.48),(4,.30),(5,.20),(6,.12),(7,.07),(8,.045)]
        vib, atk, rel = .003, .55, .8
    elif kind == "trompa":
        voices = [(-4,.45),(0,1),(4,.45)]; harm = [(1,1),(2,.78),(3,.52),(4,.34),(5,.22),(6,.13),(7,.08),(8,.05),(10,.025)]
        vib, atk, rel = .0025, .13, .3
    else:  # baixo
        voices = [(0,1)]; harm = [(1,1),(2,.42),(3,.16),(4,.06)]; vib, atk, rel = 0, .03, .25
    y = np.zeros(n)
    for cents, vg in voices:
        ff = f * 2 ** (cents / 1200)
        phase = 2*np.pi*ff*t + (vib*ff*np.sin(2*np.pi*5.1*t + cents) if vib else 0)
        for h, a in harm:
            # coro: realce de formante perto de 800/1150 Hz, sem virar synth agudo
            form = 1.0
            if kind == "coro":
                form = .45 + .9*np.exp(-((ff*h-820)/360)**2) + .55*np.exp(-((ff*h-1180)/300)**2)
            y += vg*a*form*np.sin(h*phase + .17*h)
    y *= envelope(n, atk, rel)
    if kind == "cordas":  # arco: ruído filtrado bem baixo
        noise = np.convolve(rng.normal(0,1,n), np.ones(180)/180, mode="same")
        y += noise * envelope(n,.08,.2) * .05
    y /= max(1e-9, np.max(np.abs(y)))
    cache[key] = y
    return y

def add(stem, start, wave_data, gain=1.0, pan=0.0):
    """Soma com volta no fim: caudas e reverb fecham o loop sem clique."""
    s = int(start * SR) % N; m = len(wave_data)
    left = math.sqrt((1-pan)/2); right = math.sqrt((1+pan)/2)
    idx = (s + np.arange(m)) % N
    stems[stem][idx, 0] += wave_data * gain * left * 1.414
    stems[stem][idx, 1] += wave_data * gain * right * 1.414

def note(stem, midi, start, dur, gain, pan=0.0, kind=None):
    add(stem, start, tone(midi, dur, kind or stem), gain, pan)

def drum(start, gain=1.0, pitch=58.0, dur=.75, pan=0.0):
    n = int(SR*dur); t = np.arange(n)/SR
    f = pitch * np.exp(-t*5.5) + 34
    phase = 2*np.pi*np.cumsum(f)/SR
    y = np.sin(phase)*np.exp(-t*5.2) + .35*np.sin(2*phase)*np.exp(-t*9)
    noise = np.convolve(rng.normal(0,1,n), np.ones(90)/90, mode="same")
    y += noise*np.exp(-t*22)*.5
    add("tambores", start, y, gain, pan)

def bell(start, midi=62, gain=.5):
    n = int(SR*4.2); t = np.arange(n)/SR; f = freq(midi)
    y = sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*d) for r,a,d in
            [(1,1,1.1),(2.02,.55,1.7),(2.74,.34,2.3),(3.76,.18,3.0),(5.43,.07,4.0)])
    add("sino", start, y, gain, -.12)

def cymbal(start, dur=2.4, gain=.12):
    n = int(SR*dur); t = np.arange(n)/SR
    noise = rng.normal(0,1,n)
    # passa-alta simples por diferença, swell lento
    y = np.diff(np.concatenate([[0], noise]))
    y = np.convolve(y, np.ones(24)/24, mode="same")
    y *= (t/dur)**2 * np.exp(-np.maximum(0,t-dur*.72)*4)
    add("tambores", start, y, gain, .25)

# Ré menor: i - VI - III - V. Cada acorde dura 2 compassos.
CHORDS = [([50,53,57],38), ([46,50,53],34), ([53,57,60],41), ([45,49,52],33)]
def chord_at(bar): return CHORDS[(bar//2) % 4]

for bar in range(BARS):
    t0 = bar*BAR; notes, root = chord_at(bar)
    section = bar//4  # 0 intro, 1 construção, 2 tema, 3 clímax, 4 tema, 5 respiro
    intensity = [.45,.72,1.0,1.18,.92,.55][section]
    # Pedal grave e quinta, sempre presente: peso sem infantilizar.
    note("baixo", root, t0, BAR*1.02, .34*intensity, 0, "baixo")
    note("baixo", root+7, t0, BAR*1.02, .13*intensity, -.08, "baixo")
    # Cordas graves sustentadas em vozes abertas.
    for i,m in enumerate(notes):
        note("cordas", m-12, t0, BAR*1.04, .16*intensity, -.35+.35*i, "cordas")
        if section >= 1:
            note("cordas", m, t0, BAR*1.04, .075*intensity, .35-.35*i, "cordas")
    # Coro entra como massa, não melodia cantável.
    if section != 0 or bar >= 2:
        for i,m in enumerate(notes):
            note("coro", m+12, t0, BAR*1.05, .105*intensity, -.45+.45*i, "coro")
    # Ostinato de cordas em semicolcheias a partir da construção.
    if section >= 1:
        pattern = [0,0,7,0, 3,0,7,10, 0,0,7,0, 12,10,7,3]
        for step, interval in enumerate(pattern):
            accent = 1.25 if step % 4 == 0 else .72
            note("cordas", root+24+interval, t0+step*BEAT/4, BEAT*.34,
                 .052*intensity*accent, -.28 if step%2 else .28, "cordas")
    # Tambores de guerra: desenho espaçado, sem groove pop.
    if section >= 1:
        drum(t0, .62*intensity, 55)
        drum(t0+BEAT*1.5, .34*intensity, 72, .5, -.2)
        drum(t0+BEAT*2, .72*intensity, 50)
        drum(t0+BEAT*3.5, .42*intensity, 66, .55, .2)
    if section == 3:
        for beat in range(4): drum(t0+beat*BEAT, .38, 82, .38, -.3 if beat%2 else .3)
    if bar % 8 == 0: bell(t0, 62, .34)
    if bar in (8,16): cymbal(t0-BEAT, 2.6, .10)

# Tema original das trompas: subida por graus e salto de quinta, resposta descendente.
THEME = [(69,2),(65,1),(62,1),(65,2),(67,2),(69,3),(70,1),
         (69,2),(65,1),(62,1),(64,2),(65,4),
         (69,2),(72,1),(74,1),(72,2),(70,2),(69,3),(67,1),
         (65,2),(64,1),(62,1),(61,2),(62,4)]
for start_bar, gain in [(8,.30),(16,.36)]:
    pos = start_bar*BAR
    for midi, beats in THEME:
        dur = beats*BEAT
        note("trompas", midi, pos, dur*1.08, gain, -.08, "trompa")
        note("trompas", midi-12, pos, dur*1.08, gain*.42, .12, "trompa")
        if start_bar == 16:
            note("coro", midi+12, pos, dur*1.05, .055, .25, "coro")
        pos += dur
bell(16*BAR, 74, .30); bell(20*BAR, 69, .22); bell(23*BAR, 62, .28)

def reverb(x, amount):
    """Convolução circular: a cauda do fim volta para o começo do loop."""
    n = len(x); t = np.arange(int(SR*3.8))/SR
    out = np.zeros_like(x)
    for ch in range(2):
        ir = rng.normal(0,1,len(t))*np.exp(-t*1.55)
        ir = np.convolve(ir, np.ones(160)/160, mode="same")  # sala escura
        ir /= np.sqrt(np.sum(ir**2))
        full_ir = np.zeros(n); full_ir[:len(ir)] = ir
        out[:,ch] = np.real(np.fft.ifft(np.fft.fft(x[:,ch])*np.fft.fft(full_ir)))
    return x + out*amount

def master(mix):
    mix = reverb(mix, .34)
    # Gravidade: reforço discreto abaixo de 120 Hz no domínio da frequência.
    spec = np.fft.rfft(mix, axis=0); f = np.fft.rfftfreq(len(mix),1/SR)
    spec *= (1 + .35*np.exp(-(f/105)**2))[:,None]
    mix = np.fft.irfft(spec, n=len(mix), axis=0)
    mix = np.tanh(mix*.72)/np.tanh(.72)
    rms = np.sqrt(np.mean(mix**2)); mix *= .22/max(rms,1e-9)  # perto de -13 dB RMS
    peak = np.max(np.abs(mix))
    if peak > .89: mix *= .89/peak
    return np.clip(mix,-1,1)

def write_wav(path, x):
    pcm = (x*32767).astype('<i2')
    with wave.open(path,'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())

os.makedirs('/tmp/musica-epica', exist_ok=True)
for name, gains in CFG["mixes"].items():
    mix = sum(stems[k]*float(gains[k]) for k in stems)
    wav = f'/tmp/musica-epica/{name}.wav'; write_wav(wav, master(mix))
    ogg = os.path.join(ROOT,'assets/musica',name+'.ogg')
    subprocess.run(['ffmpeg','-y','-v','error','-i',wav,'-c:a','libvorbis','-q:a','6',ogg],check=True)
    print(name, round(DUR,2),'s', os.path.getsize(ogg),'bytes')
# Trecho de prova: entrada do clímax, com fade curto nas pontas.
login = master(sum(stems[k]*float(CFG['mixes']['tema_principal'][k]) for k in stems))
start = int(15.5*BAR*SR); trecho = login[start:start+int(36*SR)].copy()
fade = int(.25*SR); trecho[:fade]*=np.linspace(0,1,fade)[:,None]; trecho[-fade:]*=np.linspace(1,0,fade)[:,None]
write_wav('/tmp/musica-epica/trecho.wav',trecho)
subprocess.run(['ffmpeg','-y','-v','error','-i','/tmp/musica-epica/trecho.wav','-c:a','libmp3lame','-q:a','3',
                os.path.join(ROOT,'ferramentas/trecho_musica_epica.mp3')],check=True)
