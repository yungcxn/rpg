from body import *
sheet(__file__, [('ink', p().cell()) for p in (front, stand, run, trip, down, bite)] + [('col', front().cell()), ('col', stand().cell())], up=66)
