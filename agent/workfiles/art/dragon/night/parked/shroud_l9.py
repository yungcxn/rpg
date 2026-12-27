"""shroud_l9: Stars on the Man's Cloak. l2 whole, the red cloak with its collar, brown hair and wrists, but instead of dry leaves the blinking stars of l8 are in its cloth, outside and in, and they fall out of it"""
from night import *
import shroud_l2 as l2, shroud_l3 as l3, shroud_l8 as l8
COATS = ('black', 'white', 'violet')
hide = l2.hide
def cloth(p, q): return l8.sewn(p, q, l2.cloth(p, q))
def after(px, q, P): l2.after(px, q, P); q.mass = set(px)
def over(put, q): l3.over(put, q)
