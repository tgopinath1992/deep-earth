#!/usr/bin/env python3
"""Synthesises every sound in the game. Original work, no samples used."""
import math, random, struct, wave, pathlib
R = 22050; OUT = pathlib.Path(__file__).resolve().parent.parent / "audio"; random.seed(4)
def write(name, s, peak=0.8):
    m = max(abs(x) for x in s) or 1
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in s))
def noise(n, cut):
    y = 0; o = []
    for _ in range(n): y += cut * (random.uniform(-1, 1) - y); o.append(y)
    return o
def thud(d, f0, f1, cut, mix):
    n = int(d*R); ns = noise(n, cut); ph = 0; o = []
    for i in range(n):
        t = i/n; ph += 2*math.pi*(f1+(f0-f1)*math.exp(-t*9))/R
        o.append((math.sin(ph)*(1-mix)+ns[i]*mix*3)*math.exp(-t*6)*min(1, i/60))
    return o
def bells(notes, d, gap, parts=((1,1),(2.01,.4),(3.9,.15))):
    n = int((d+gap*len(notes))*R); o = [0.0]*n
    for k, f in enumerate(notes):
        st = int(k*gap*R)
        for i in range(int(d*R)):
            if st+i < n: o[st+i] += sum(a*math.sin(2*math.pi*f*m*i/R) for m, a in parts)*math.exp(-i/R*(5/d))*min(1, i/80)
    return o
write("dig", thud(.14, 190, 70, .35, .6), .6)
write("break", thud(.42, 120, 42, .5, .7))
write("blast", thud(1.1, 95, 28, .28, .6), .95)
write("coin", bells([988, 1319], .22, .05), .45)
write("buy", bells([523, 784], .25, .06), .5)
write("spark", bells([1568, 2093, 2637], .25, .035), .5)
write("find", bells([523, 659, 784, 1047, 1319], .9, .11), .7)
write("layer", bells([131, 196, 262], 2.2, .22, ((1,1),(1.5,.3),(2.76,.3),(5.4,.1))), .8)
L = 16*R; o = [0.0]*L   # whole-number cycles keep the loop seamless
for f, a, lfo in ((55,.5,1),(82.5,.3,2),(110,.22,3),(164.8125,.12,1),(220,.06,5)):
    f = round(f*16)/16
    for i in range(L): o[i] += a*math.sin(2*math.pi*f*i/R)*(.65+.35*math.sin(2*math.pi*lfo*i/L))
for k in range(9):
    st = random.randrange(L); f = random.choice([440, 523.25, 659.25, 784])
    for i in range(int(2.5*R)): o[(st+i) % L] += .09*math.sin(2*math.pi*f*i/R)*math.exp(-i/R*2.2)*min(1, i/400)
write("cave", o, .6)
