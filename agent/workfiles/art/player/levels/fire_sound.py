# fire_sound.py: the sound of page6's fire clips, laid at their events (page6/<clip>.ev) -> page6/<clip>.wav; one shared by a b c: strike (boots tear the turf, fire takes with a whoomp), burning, catch, through
import numpy as np, os, sys, wave
D = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../../scratch/player/page6')) + '/'; R = 44100; rng = np.random.default_rng(9)
def env(n, a, d): t = np.arange(n) / R; return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / d)
def band(x, f, q):
    lo = bp = 0.; o = np.empty(len(x)); g = 2 * np.sin(np.pi * np.minimum(f, 9000) / R); k = 1 / q
    for i in range(len(x)): lo += g[i] * bp; hi = x[i] - lo - k * bp; bp += g[i] * hi; o[i] = bp
    return o
def noise(s): return rng.uniform(-1, 1, int(s * R))
def swept(s, f0, f1, q=1.): n = int(s * R); return band(noise(s)[:n], np.geomspace(f0, f1, n), q)
def thud(f, s, v): n = int(s * R); t = np.arange(n) / R; return v * np.sin(2 * np.pi * np.cumsum(f * (1 + 1.2 * np.exp(-t / .018))) / R) * env(n, .002, s * .3)
def mix(*L):
    n = max(int(a * R) + len(x) for a, x in L); o = np.zeros(n)
    for a, x in L: i = int(a * R); o[i:i + len(x)] += x
    return o
def crackle(s, rate, v):                                 # dry stalks: pops of all sizes, never even, over a low breathing roar
    n = int(s * R); t = np.arange(n) / R; fade = np.minimum(1, t / .08) * np.minimum(1, (s - t) / (s * .35)); o = band(noise(s)[:n], 330 + 130 * np.sin(2 * np.pi * 2.3 * t), .8) * .5 * v * fade * (1 + .35 * np.sin(2 * np.pi * 7.1 * t)); at = 0
    while True:
        at += rng.exponential(1 / rate)
        if at > s - .06: return o
        f = rng.uniform(1500, 5200); m = int(.03 * R); p = band(noise(.03)[:m], np.full(m, f), 2.) * env(m, .0004, rng.uniform(.002, .008)) * v * rng.uniform(.5, 2.6); i = int(at * R); o[i:i + m] += p * fade[i]
def whoomp(v, low=70): n = int(.42 * R); x = band(noise(.42)[:n], 260 + 1900 * np.exp(-((np.arange(n) / R - .07) / .07) ** 2), .8) * env(n, .06, .11); return mix((0, x * 1.5 * v), (.035, thud(low, .3, .8 * v)))
WHAT = dict(strike=lambda: mix((0, swept(.13, 900, 3300, .9) * env(int(.13 * R), .01, .05) * 1.1), (.01, thud(105, .16, .6)), (.09, whoomp(.8)), (.25, crackle(1.35, 22, .55)), (1.55, swept(.55, 4200, 2500, .6) * env(int(.55 * R), .08, .16) * .16)),
    catch=lambda: mix((0, whoomp(1.1, 60)), (.12, crackle(2.7, 26, .5))), through=lambda: mix((0, swept(.2, 700, 4200, 1.2) * env(int(.2 * R), .05, .06) * 1.3), (.07, whoomp(1.35, 52)), (.16, crackle(2.7, 28, .5))))
for clip in ('flame3', 'through5'):
    o = np.zeros(int((190 * .033 + .6) * R) + 4 * R)
    for e in open(f'{D}{clip}_a.ev').read().split(): f, w = e.split(':'); x = WHAT[w](); i = int(int(f) * .033 * R); o[i:i + len(x)] += x
    o = o[:int((190 * .033 + .6) * R)]; o = np.tanh(o * 1.3); o *= .11 / np.sqrt(np.mean(np.sort(o ** 2)[-R:])); print(clip, 'peak %.2f' % np.max(np.abs(o)))
    f = wave.open(f'{D}{clip}.wav', 'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((np.clip(o, -1, 1) * 32767).astype('<i2').tobytes()); f.close()
