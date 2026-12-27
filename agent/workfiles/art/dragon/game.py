# game.py <file> [<level>] | <file> look <move> [level] [every] [w h]: the dragon's moves as the game takes them. it is the alien's exporter (../alien/game.py, read there how a
# file of moves looks) with our folder game/; out: scratch/dragon/game/<file>_<level>.pkl and look.png. then tight.py packs them; both files of a level go to assets/dragon
import os
exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'alien', 'game.py')).read().replace('scratch/alien', 'scratch/dragon'), 'game.py', 'exec'))
