# skins.py: the flag's colours, black and gold (picked 2026-12-24): the cloth, its drawing, the pole, fire, what flies off, the
# flying skull and the dead crew, at all three levels; tricorn.py asks FLAG for every tone
import math
def M(t, **k): return {**dict(zip(*t.split('>'))), **k}      # 'kn>rw' k becomes r, n becomes w
class Skin:
    """three of everything, a level each. field: cloth and its folds; hem: M over 'r' (2) and 'bn' (3); bone: the drawing's lit tones; dark: the drawing unlit;
    fire: hot, middle, end, rim; pole: M over the pole's tones; kinds: what flies off (often, seldom, in a hit); tint: M a kind; men: M over his crew's clothes"""
    def __init__(s, name, **k):
        s.name = name; s.field = ('kw', 'kn', 'kn'); s.hem = ({}, {}, {}); s.bone = {}; s.dark = 'bbb'; s.fire = ('sorw', 'sorw', 'Wybn'); s.pole = ({}, {}, {}); s.arc = ('Wyn', 'sor', 'Wyb'); s.jab = ('Wyn', 'Wso', 'Wyb')
        s.kinds = (('thread', 'rag', 'thread'), ('cinder', 'scrap', 'cinder'), ('tongue', 'rag', 'tongue')); s.tint = {}; s.ember = None; s.crown = ('Wsor', 'Wsor', 'Wyyb'); s.patch = 'su'; s.motif = None; s.eyes = 'bsW'
        s.men = (CREW1, CREW2, CREW3); s.sash = ('', 'rw', 'sr'); s.cape = 'kn'; s.steel = ('oouw', 'Wybs', 'Wybs'); s.skullfire = 'Wybn'; s.seam = 'ysW'; s.blood = 'thread'; s.metal = {}; s.eyeglow = ('so', 'Wb'); s.__dict__.update(k)
# over the puppet's letters: r coat, w its dark and the boots, n hat and trousers, b their light, s trim, o u skin and plaits, W y the sign on the hat
CREW1 = M('rwnbsouWyge>kkknukkyyWk')
CREW2 = M('rwnbsouWyge>nkknrkkWysk')
CREW3 = M('rwnbsouWyge>nknbskkWysk')
# what lies on the skull, over its own grid: (dx from the skull's left, dy from its top, rows), the same on the cloth and in the air
BANDANA = ((0, -1, '.rrrrr. rrsrrrr rrrrrsr wwwwwww'), (5, 1, '.rrrrrrrrr. rrsrrrrrsrr wwwwwwwwwww'), (0, 0, '....rrrrrrr.... ..rrsrrrrsrrr.. .rrrrrrsrrrrrr. rrsrrrrrrrrsrrr wwwwwwwwwwwwwww'))
def on_skull(motif, l):                              # {(x, y): letter} from the skull's own left and top
    if not motif: return {}
    dx, dy, t = motif[l - 1]; return {(dx + x, dy + y): c for y, r in enumerate(t.split()) for x, c in enumerate(r) if c != '.'}
FLAG = Skin('black and gold', dark='www', hem=({}, M('r>s'), M('bn>sr')), motif=BANDANA, field=('kw', 'kw', 'kw'), fire=('sorw', 'sorw', 'Wsrw'), pole=(M('n>s'), {}, M('uw>rw')), arc=('Wso', 'Wso', 'Wsr'), jab=('Wso', 'Wso', 'Wsr'), crown=('Wsor',) * 3,
        tint=dict(thread=M('ukw>srk'), rag=M('kn>rw'), tongue=M('Wybn>Wsrw')), skullfire='Wsrw', seam='sss', eyes='sss', eyeglow=('so', 'sW'), men=(M('rwnbsouWyge>wkkwrkkysWk'), M('rwnbsouWyge>wkkwrkkWssk'), M('rwnbsouWyge>wkkrskkWssk')), sash=('rw', 'rw', 'rw'), cape='rw', steel=('oouw', 'Wybs', 'Wsos'))
def rimmed(px, e): return {**{(x + a, y + b): e for x, y in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **px}
