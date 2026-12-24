# now.py: today's picked levels 2 and 3, nothing changed, through the same clips. DRAKE_LOOK=now python3 build.py show_levels
from scene import *
FORM = {2: Form(2), 3: Form(3)}
def PEAK(level):
    c = Stage(); me = Drake(c, 100, 84, level)
    def s(): yield from me.stand(10); yield from me.roar(28); yield from me.stand(40)
    return c.film(s(), n=144)
