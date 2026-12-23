from body import *
sheet(__file__, [('ink', p().cell()) for p in (front, stand, wait, rear, clash, sit)] + [('col', front().cell()), ('col', stand().cell())], up=60)
