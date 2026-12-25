# tight.py [<file>_<level> ..]: scratch/zombie/game's films packed as scratch/zombie/tight/<file>_<level>.png .txt .num.txt; the alien's packer (../alien/tight.py) on our folders
import os
exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'alien', 'tight.py')).read().replace('scratch/alien', 'scratch/zombie'), 'tight.py', 'exec'))
