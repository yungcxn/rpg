# page.py: the looks as breathing panes beside the player, and the page's spec (scratch/mobs/2026-12-23-picked-mobs.txt)
from base import *
import open1 as A, open2 as B, open3 as C, open4 as D, open5 as E, open6 as G, open7 as H
OUT = '/home/can/Documents/rpg/agent/scratch/mobs/picked'; REL = 'agent/scratch/mobs/picked'
def breathe(c):                                 # the upper body sinks one px, the row it closes over is the one at 45 % of the height
    top = min(y for _, y in c.px); cut = round(top * .45); return Cell({**{(x, y): v for (x, y), v in c.px.items() if y > cut}, **{(x, y + 1): v for (x, y), v in c.px.items() if y < cut}, **{(x, y): v for (x, y), v in c.px.items() if y == cut and False}}, c.glow)
def pane(name, figs, w=112, h=76):              # figs: one body, or several side by side
    s = Scene(w, h); cs = [f if isinstance(f, Cell) else cell(f) for f in figs]
    for f in range(2):
        s.frame(); s.put(player('idle', 'right', f), 14, h - 14); x = 30
        for c in cs:
            lo, hi = min(q for q, _ in c.px), max(q for q, _ in c.px); s.put(breathe(c) if f else c, x - lo + (max(0, (w - 34 - (hi - lo)) // 2) if len(cs) == 1 else 0), h - 14); x += hi - lo + 6
    s._close(); im = Image.new('RGB', (w * 2, h))
    for i, q in enumerate(s.frames): im.paste(q, (i * w, 0))
    im.save(f'{OUT}/{name}.png'); return f'{REL}/{name}.png cell {w},{h} ms 480 hold 0'
def circling(kind, body):                       # the shadows wheel round him, then one stops, shrinks its ring and the bird lands
    s = Scene(176, 96); n = 72; down = cell(body)
    for f in range(n):
        s.frame(); k = max(0, min(1, (f - 40) / 16)); land = f >= 58
        for j in range(1 if kind == 'c' else 3):
            a = f * .1 + j * 2.1; r = 1 - (k if j == 0 else 0); x, y = 88 + math.cos(a) * 58 * r, 52 + math.sin(a) * 26 * r
            if not (land and j == 0): s.flat(Cell(C.shadow(kind, (f + j * 3) // 6 % 2).px), x, y)
        s.put(player('idle', 'down', f // 16), 88 if f < 50 else min(120, 88 + (f - 50) * 4), 60)
        if land: s.put(down, 88, 56, lift=max(0, 60 - (f - 58) * 14))
    s._close(); im = Image.new('RGB', (176 * n, 96))
    for i, q in enumerate(s.frames): im.paste(q, (i * 176, 0))
    im.save(f'{OUT}/shadow_{kind}.png'); return f'{REL}/shadow_{kind}.png cell 176,96 ms 33 hold 300'
from stage import Image
o = H.old
STEPS = [
 ('Old hag, was the bride', 'She only comes while you look away. Turn your back on purpose, hear three steps, turn into the lunge.', [('bent double, a candle', A.hag_a()), ('far too tall', A.hag_b()), ('on all fours', A.hag_c())]),
 ('Demon', 'Every cut lights one of his five flames and he throws as many as burn. Light three, stop, let him spend them: cold, he is open.', [('bull, five chimneys on the back', A.dem_a()), ('one giant hand, five claws', A.dem_b()), ('squats in burnt wings', A.dem_c()), ('snake, five spines', A.dem_d())]),
 ('Vulture', 'They circle until you are below half your hearts. Stand still and they take you for dead: they come down early.', [('the mourner, wings like a coat', C.vul_a()), ('dead long ago', C.vul_b()), ('fat with the dead', C.vul_c())]),
 ('Skeleton', 'Falls to a heap and gets up once, then stays dead. Strike the heap: what you knock out of it, he stands up without.', [('hunched, rusty falchion', B.skel_a()), ('what is left of a knight', B.skel_b()), ('put together wrong', B.skel_c())]),
 ('Rotten cobra', 'Her own poison eats her: lure her across a pool and the spine lies bare.', [('hood in holes, ribs out', B.cob_a()), ('skull on a bare spine', B.cob_b()), ('swollen, skin in rags', B.cob_c())]),
 ('Business suit, was the plague doctor', 'Throws poison from the briefcase. He can only breathe in his own cloud: keep him out of it and he chokes.', [('marabou stork', C.suit_a()), ('smog machine', C.suit_b()), ('giant fly', C.suit_c())]),
 ('Swordsman, a Japanese mecha', 'The hardest one. As many clicks as cuts will come. Three parried cuts overheat him and the back plates open.', [('the general', D.mec_a()), ('the wanderer, one lens', D.mec_b()), ('four arms, four blades', D.mec_c())]),
 ('Gunslinger, a robot', 'Six lamps are six shots, and they bounce. Count: when he loads, the cylinder swings out and he is open.', [('the chest is the cylinder', D.gun_a()), ('a walking revolver', D.gun_b()), ('coat over pipes, two guns', D.gun_c())]),
 ('Lumberjack, a robot', 'Runs with the saw and can not stop. Stand before a tree: he is stuck, but each tree falls and works only once.', [('forest machine', D.lum_a()), ('a saw mill that got up', D.lum_b()), ('two saws for arms', D.lum_c())]),
 ('Butcher, a monster', 'The hook drags you in. Let it, and strike in the moment you arrive: too early clinks, too late and it bites.', [('no head, the ribs are the jaw', E.but_a()), ('ox skull on the meat', E.but_b()), ('a heap that climbs on hooks', E.but_c())]),
 ('Berserker, a monster', 'Every hit makes him quicker and longer mad. Stop hitting: mad he bleeds by himself and drops to his knees.', [('boar', E.ber_a()), ('flayed, four arms', E.ber_b()), ('bear, axes grown in', E.ber_c())]),
 ('Man with the sack', 'Sprints, then three spins that travel. A tree, a stone or another mob stops the spin dead; free of it he reels.', [('sewn from many', G.sac_a()), ('the sack is all of him', G.sac_b()), ('bones in a long coat', G.sac_c())]),
 ('Beekeeper, nobody inside', 'On him the bees swallow every blow. Lure the swarm far out and be back at him before it is.', [('wax in a coat', G.bee_a()), ('a dead man as the hive', G.bee_b()), ('wasp in a hive gown', G.bee_c())]),
 ('Zombie cowboy on a motorbike', 'Passes with the lasso. Cut the rope while it is taut and he is off; be at the bike before he crawls back.', [('the plain one', G.cow_a()), ('the bike is dead too', G.cow_b()), ('grown into the saddle', G.cow_c())]),
 ('Hellhound', 'Shoots its heads, they run and bite alone while the body charges and grows new ones. A cut on a glowing stump burns it shut.', [('three full heads', [H.hel_a(), H.head_a()]), ('heads bud from the back', [H.hel_b(), H.head_a()]), ('fire in the stumps, burning skulls', [H.hel_c(), H.head_c()])]),
]
if __name__ == '__main__':
    t = ['title Picked mobs: new looks, no humans left', '']
    for i, (name, look, sets) in enumerate(STEPS):
        t += [f'step {name}', f'look {look}']
        for j, (label, f) in enumerate(sets): t.append(f'pane {label} | ' + pane(f'p{i + 1}{"abcd"[j]}', f if isinstance(f, list) else [f], 128 if isinstance(f, list) else 112))
        t.append('')
        if name == 'Vulture': t += ['step Vulture shadow', 'look Only the shadow on the grass, before the bird is there. Any shadow goes with any bird.'] + [f'pane {l} | ' + circling(k, b) for l, k, b in (('true wings, open feathers', 'a', C.vul_a()), ('bones, light falls through', 'b', C.vul_b()), ('three as one ring, it closes over you', 'c', C.vul_c()))] + ['']
    for name, look, a, b in (('Ogre', 'Now a green swamp brute, a design of our own. Make him strike the same spot twice: the ground gives and he sinks in to the belt.', [o('ogre', 'walk1_d', {})], [H.ogre()]),
                             ('Wolves', 'Only the colour is new, and they never attack the werewolf. Get to the scarred leader: without him the pack runs.', [o('wolves', f, {}) for f in ('walk1_r', 'hit_r')], [o('wolves', f, H.WOLF) for f in ('walk1_r', 'hit_r')]),
                             ('Headless man', 'Only the skin is new, dead and grey. He hears running, rolling and cutting; walk and he is deaf. Cut the head as it flies back.', [o('headless', 'walk1_r', {})], [o('headless', 'walk1_r', H.GREY)])):
        k = name.split()[0].lower(); w = 128 if len(a) > 1 else 112; t += [f'step {name}', f'look {look}', 'pane before | ' + pane(k + '_a', a, w), 'pane after | ' + pane(k + '_b', b, w), '']
    t += ['step Imp', 'look Taken as he is. New: three share one fire and pass it from hand to hand. Strike the one who holds it.', 'pane imp | ' + pane('imp', [o('imp', f, {}) for f in ('walk1_r', 'wind_r')]), '']
    open(f'{os.path.dirname(OUT)}/2026-12-23-picked-mobs.txt', 'w').write('\n'.join(t))
