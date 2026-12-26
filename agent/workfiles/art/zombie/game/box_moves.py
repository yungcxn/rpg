# box_moves.py: him at the box (boxjaw.py b, The Nails), for game.py: a sheet by the body's level. only what he does with it: idle, walk, run, dash, land, halt, hurt, tired are him's own (him_moves.py), the chain
# hangs from mark hand. he never strikes. box, lid, arms and chain are no px here: case_moves.py has the pictures, jaws.py is the rule
# pull: he leans back into the chain and gives it slack; light and heavy begin with it, and on the third frame of throwing one out (jaws.py spit) it comes again. ends on the first frame of idle
from game import *
import him_moves as H, boxjaw as J
from him_moves import Key, numbers, marks
NAMES = ('pull',)
class Puller(H.Him):                                 # picked from all four sides as he is: no lean, no bow from the front and behind
    def live(s):
        q = s.p; s.p = copy.copy(q); s.p.seen = '' if s.side_ == 'right' else s.side_
        try: return super().live()
        finally: s.p = q
    def play(s, *ks): yield from Zombie.play(s, *ks)
def pull(me): yield from me.play(Key(J.PULL, 5, how='both'), Key(J.GIVE, 4, how='into'), Key(J.GIVE, 9)); yield from me.settle(7)
def moves(name, f, level): return H.acted(pull, f, level, Puller)
