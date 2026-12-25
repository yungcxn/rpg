# game.py <file> [<level>] | <file> look <move> [level] [every] [w h]: the zombie's moves as the game takes them. it is the alien's exporter (../alien/game.py, read there how a
# file of moves looks) run on our own stage: here scene, MINE and the folder game/ are the zombie's; out: scratch/zombie/game/<file>_<level>.pkl and look.png
import os
_like = lambda name: compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'alien', name)).read().replace('scratch/alien', 'scratch/zombie'), name, 'exec')
exec(_like('game.py'))
