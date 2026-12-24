"""What the free-roam street of Tap Seac adds to the court of the basketball game (tapseac.py): so far the railings that close the ground towards the two side streets. Writes game/assets/world/street_tapseac.stg. Usage: world_street.py"""
import numpy as np, env as E, tapseac as T
from world_lib import Mesh, write
L = np.pi / 2; h = E.hexc
TH = dict(sun=E.SUN, light=np.array([1.10, .99, .83]), shade=np.array([.55, .50, .66]), haze=h('#efc09a'), haze_d=80, haze_k=.62, glow=.2, shutters=[h('#2f5c48')], arcade=[(.98, .74, .40)])
def rail(m, x, z0, z1):                                                 # along z: posts, two bars, a flat hand rail, a stone kerb under it
    c = h(T.GREEN); n = max(1, round((z1 - z0) / 1.6))
    with m.of(T.PLASTER): m.box((x - .14, 0, z0), (x + .14, .14, z1), h('#c8c0ae'), 'xXYzZ')
    for z in np.linspace(z0 + .08, z1 - .08, n + 1): m.cyl((x, .1, z), (x, 1.02, z), .036, .036, c, 7); m.blob((x, 1.10, z), (.06, .06, .06), c * 1.1, 1, 7, 4)
    for y, r in ((.34, .018), (.66, .018), (1.02, .032)): m.cyl((x, y, z0 + .05), (x, y, z1 - .05), r, r, c, 6)
    for z in np.arange(z0 + .24, z1 - .1, .20): m.cyl((x, .34, z), (x, .66, z), .010, .010, c, 4)
def build():
    m = Mesh(TH); rail(m, -10., 12.95, 19.42); rail(m, 13.2, 12.45, 19.42); write('street_tapseac', dict(solid=m.pack()))
if __name__ == '__main__': build()
