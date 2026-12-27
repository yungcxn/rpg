# tight.py [<file>_<level> ..]: scratch/dragon/game's films packed as scratch/dragon/tight/<file>_<level>.png .txt; the alien's packer (../alien/tight.py) on our folders
import os
exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'alien', 'tight.py')).read().replace('scratch/alien', 'scratch/dragon'), 'tight.py', 'exec'))
