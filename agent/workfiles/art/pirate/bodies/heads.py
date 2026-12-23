# heads.py: the heads, set level facing -> pieces (x, y, rows[, late]); letters of glyph.py, '.' keeps j's px, '_' clears; a file a set
import glob, os
H = {}
def put(k, *p): H[k] = list(p)
for q in sorted(glob.glob(os.path.dirname(os.path.abspath(__file__)) + '/set_?.py')): exec(open(q).read())
