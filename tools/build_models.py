"""The 3D models of Deep Earth.  Blender -b --factory-startup -P tools/build_models.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../addons/bt_engine/tools")
from models_common import *

ORANGE, STEEL, DARK, CREAM, HAZARD = '#f07a24', '#b4bcc8', '#3f4654', '#f4e6d0', '#ffc62e'
bit(); cloud(); slab(); disc(); star(); pine(); tree(); bush(flower='#ff9ab8'); flower(); grass(); rock('rock')
def eyes_on(m, x, y, z, r, c='#fff0a0'): [m.ball((r, r * 1.2, r * .6), (x * k, y, z), c, mat=GLOW) for k in (-1, 1)]

# ---- the rig: its lowest legs on y = 0, its drill going down to y = -1.6 ----
m = Model('rig', ground=False, ao=.9)
m.lathe([(0, .55), (.72, .55), (.95, .75), (1.0, 1.15), (.9, 1.6), (.66, 1.98), (.36, 2.14), (0, 2.18)], (0, 0, 0), ('#c0501a', '#ff9a3a'), n=28, mat=SHINY); m.ring(.99, .075, (0, 1.12, 0), CREAM, r=(90, 0, 0), n=32, m=8); m.ring(.78, .09, (0, .6, 0), DARK, r=(90, 0, 0), n=28, m=8, mat=METAL); m.cyl(.52, .34, (0, .28, 0), STEEL, n=22, mat=METAL)
m.ball((.56, .46, .34), (0, 1.5, .66), '#ffd98a', mat=WINDOW); m.ring(.55, .07, (0, 1.48, .7), DARK, r=(-14, 0, 0), n=26, mat=METAL)
m.ball((.3, .26, .24), (0, 1.42, .62), '#f0a04a'); m.ball((.14, .09, .1), (0, 1.36, .84), '#fff1e0'); m.ball(.035, (0, 1.4, .93), '#2a1a18', n=1); m.eyes(.11, 1.5, .82, .04); m.ball((.31, .16, .25), (0, 1.58, .6), HAZARD, cut=0.0)
for k in (-1, 1):
    m.cyl(.1, .9, (.52 * k, 1.9, -.34), DARK, n=12, mat=METAL); m.ring(.11, .03, (.52 * k, 2.78, -.34), STEEL, r=(90, 0, 0), n=14, m=6, mat=METAL); m.cyl(.16, .1, (.5 * k, .84, .82), DARK, r=(80, 20 * k, 0), n=14); m.ball((.13, .13, .07), (.52 * k, .84, .94), '#fff4b0', mat=GLOW)
    for z in (-.72, .62): m.tube([(.72 * k, .85, z * .7), (1.25 * k, 1.0, z), (1.42 * k, -.6, z * 1.25)], [.11, .1, .09], STEEL, mat=METAL); m.ball(.15, (1.25 * k, 1.0, z), ORANGE); m.box((.44, .14, .4), (1.42 * k, -.72, z * 1.25), HAZARD, bevel=.05); m.box((.45, .05, .1), (1.42 * k, -.67, z * 1.25), DARK, bevel=.01)
m.cyl(.14, .14, (0, 2.14, 0), DARK, n=14); m.ball((.12, .15, .12), (0, 2.34, 0), '#ffb02a', mat=GLOW); [m.ball(.035, (.98 * math.sin(a), 1.12, .98 * math.cos(a)), STEEL, n=1, mat=METAL) for a in [i * .45 for i in range(14)]]
m = Model('cone', ground=False, ao=.7); m.lathe([(0, -1.05), (.09, -.92), (.22, -.62), (.36, -.3), (.5, 0), (.6, .24), (.54, .38), (0, .38)], (0, 0, 0), ('#7a828e', '#c8d0da'), n=24, mat=METAL)
P = []
for i in range(64): f = i / 63; a = f * math.tau * 4.2; r = .08 + .55 * f; P.append((r * math.cos(a), -.94 + 1.2 * f, r * math.sin(a)))
m.tube(P, [.03 + .06 * (i / 63) for i in range(64)], '#e8b04a', n=6, mat=METAL)
# ---- machines, about 1.2 high, looking to +z ----
def track(m, x, c=DARK): m.box((.26, .34, 1.05), (x, 0, 0), c, bevel=.15, seg=3); [m.cyl(.1, .06, (x + (.13 if x > 0 else -.19), .17, z), ORANGE, r=(0, 0, -90), n=12) for z in (-.34, 0, .34)]; [m.box((.28, .04, .06), (x, .33, -.4 + i * .16), '#5a6272', bevel=.01) for i in range(6)]
m = Model('mole'); [track(m, .38 * k) for k in (-1, 1)]; m.ball((.44, .4, .52), (0, .62, -.02), ('#c85a1e', '#ff9a3a'), mat=SHINY); m.ball((.34, .26, .2), (0, .66, .36), '#3a2a24'); eyes_on(m, .13, .7, .53, .07); m.cyl(.14, .14, (0, .98, -.05), DARK, n=12); m.ball((.15, .15, .1), (0, 1.1, .03), '#fff0a0', mat=GLOW); [m.cyl(.07, .3, (.22 * k, .9, -.38), DARK, n=10, r=(-20, 0, 0)) for k in (-1, 1)]
m = Model('mole_bit', ground=False); m.cyl(.24, .62, (0, 0, 0), STEEL, top=.012, n=16, r=(90, 0, 0), mat=METAL, joint=turnz(0, 0, 9)); P = [(.23 * (1 - f) * math.cos(f * 16), .23 * (1 - f) * math.sin(f * 16), f * .6) for f in [i / 30 for i in range(30)]]; m.tube(P, .03, HAZARD, n=5, mat=METAL, joint=turnz(0, 0, 9))
m = Model('hammer'); [m.tube([(.62 * math.cos(a), 0, .62 * math.sin(a)), (.14 * math.cos(a), 1.35, .14 * math.sin(a))], [.07, .06], STEEL, mat=METAL) or m.box((.28, .1, .28), (.64 * math.cos(a), 0, .64 * math.sin(a)), HAZARD, bevel=.04) for a in (.52, 2.62, 4.71)]; m.cyl(.24, .36, (0, 1.22, 0), DARK, n=18, mat=METAL); m.ring(.25, .05, (0, 1.4, 0), HAZARD, r=(90, 0, 0), n=20, m=6); m.cyl(.13, .2, (0, 1.58, 0), STEEL, n=14, mat=METAL); m.tube([(.2, 1.5, 0), (.5, 1.4, -.1), (.46, .9, -.2), (.34, .5, -.2)], .045, DARK)
m = Model('hammer_bit', ground=False); m.cyl(.1, .8, (0, .2, 0), STEEL, n=14, mat=METAL); m.cyl(.16, .24, (0, .02, 0), DARK, top=.14, n=14, mat=METAL); m.cyl(.16, .1, (0, .96, 0), HAZARD, n=14)
m = Model('laser'); [m.tube([(.5 * k, 0, z), (.26 * k, .4, z * .6), (0, .55, 0)], .08, '#2a9a92') or m.box((.26, .1, .24), (.52 * k, 0, z), '#1f7a74', bevel=.04) for k in (-1, 1) for z in (-.38, .36)]; m.cyl(.14, .24, (0, .5, 0), DARK, n=14)
m = Model('laser_top', ground=False); m.box((.56, .5, .74), (0, -.22, -.08), '#2ab0a4', bevel=.12, seg=3); m.box((.3, .1, .5), (0, .27, -.1), CREAM, bevel=.04); m.cyl(.2, .22, (0, .04, .24), DARK, r=(90, 0, 0), n=16, mat=METAL); m.ball((.13, .13, .07), (0, .04, .47), '#ff4a2a', mat=GLOW); [m.box((.03, .24, .4), (.3 * k, -.08, -.1), CREAM, bevel=.01) for k in (-1, 1)]; m.tube([(.2, .1, -.4), (.4, .0, -.62), (.2, -.4, -.5)], .05, DARK)
m = Model('beam', ground=False, ao=0); m.cyl(.055, 1, (0, 0, 0), '#ffffff', n=8, bevel=0, r=(90, 0, 0), mat=GLOW)
m = Model('thumper'); m.cyl(.5, .14, (0, 0, 0), DARK, n=24, mat=METAL); m.cyl(.16, .3, (0, .12, 0), STEEL, n=14, mat=METAL); m.lathe([(0, .4), (.24, .42), (.4, .6), (.42, .86), (.3, 1.06), (.16, 1.12), (0, 1.12)], (0, 0, 0), ('#5a2a9a', '#a86ae8'), n=22, mat=SHINY); m.cyl(.1, .26, (0, 1.1, 0), DARK, n=12); m.ball(.1, (0, 1.4, 0), '#e0a0ff', mat=GLOW); [m.box((.1, .24, .05), (.4 * math.sin(a), .6, .4 * math.cos(a)), '#e8b0ff', r=(0, math.degrees(a), 0), bevel=.02, mat=GLOW) for a in [i * math.tau / 6 for i in range(6)]]; [m.tube([(.36 * k, .9, 0), (.66 * k, .94, 0), (.66 * k, .5, 0), (.4 * k, .24, 0)], .06, DARK, mat=METAL) for k in (-1, 1)]
m = Model('wave', ground=False, ao=0); m.ring(1, .05, (0, 0, 0), '#d08aff', r=(90, 0, 0), n=32, m=5, mat=GLOW)
m = Model('plasma'); [m.box((.3, .2, .34), (.34 * k, 0, z), CREAM, bevel=.06) or m.box((.12, .3, .14), (.24 * k, .16, z * .7), STEEL, bevel=.03, mat=METAL) for k in (-1, 1) for z in (-.34, .34)]; m.cyl(.2, .5, (0, .06, 0), DARK, n=14, mat=METAL); m.box((.8, .12, .8), (0, .06, 0), DARK, bevel=.04)
m = Model('plasma_top', ground=False); m.cyl(.3, .84, (0, 0, -.5), CREAM, top=.26, r=(90, 0, 0), n=20, mat=SHINY); m.ring(.3, .05, (0, 0, -.4), ORANGE, n=22, m=7); m.ring(.28, .05, (0, 0, .2), ORANGE, n=22, m=7); m.cyl(.24, .2, (0, 0, .3), DARK, r=(90, 0, 0), n=18, mat=METAL); m.cyl(.17, .34, (0, 0, .46), '#f07aff', top=.03, r=(90, 0, 0), n=14, mat=GLOW); [m.ball((.04, .13, .24), (.27 * k, .04, -.1), '#e85aff', mat=GLOW) for k in (-1, 1)]; m.tube([(-.1, .3, -.3), (-.1, .48, -.15), (-.1, .48, .05), (-.1, .28, .16)], .04, ORANGE)
# ---- rock: one piece of the wall, drawn in the colour of its layer, and what glows in it ----
def lump(name, seed, sq=False):
    m = Model(name, ao=.9); R = random.Random(seed)
    for i in range(3):  # a few big plain shapes, so the machines stand out
        x = -.62 + .62 * i + R.uniform(-.05, .05); g = R.uniform(.88, 1.0); c = tuple(v * g for v in (1, 1, 1))
        if sq: m.box((.66, 1.04, .62), (x, R.uniform(-.02, .06), R.uniform(-.1, .04)), c, bevel=.1, r=(0, R.uniform(-10, 10), 0))
        else: m.ball((.46, .56, .42), (x, .5 + R.uniform(-.05, .05), R.uniform(-.06, .04)), c, n=3)
    m.box((1.9, 1.06, .5), (0, 0, -.36), (.62, .62, .62), bevel=.05)
lump('lump1', 3); lump('lump2', 9); lump('block1', 5, True); lump('block2', 12, True)
m = Model('seam', ground=False, ao=0); [m.tube([(x - .4, y, .4), (x - .14, y + .16, .48), (x + .1, y - .02, .46), (x + .4, y + .14, .38)], [.02, .06, .05, .012], '#ffffff', n=5, mat=GLOW) for x, y in ((-.3, .3), (.35, .72))]
m = Model('crust', ground=False, ao=.5)
m.cyl(1.0, .14, (0, -.02, 0), '#ffffff', top=.94, n=40, bevel=.05)
for i in range(5): a = i * 1.26 + .4; m.ball((.24, .1, .2), (.66 * math.cos(a), .1, .66 * math.sin(a)), (.88, .88, .88), n=2)
m = Model('chunk', ground=False, ao=.5); m.ball((.2, .17, .18), (0, 0, 0), '#ffffff', lumps=.35, seed=4)
m = Model('crack', ground=False, ao=0); m.poly([(0, 0), (.3, .05), (.55, -.02), (1, .05), (.56, .05), (.32, .13), (.04, .07)], .02, (0, 0, 0), '#ffffff', r=(-90, 0, 0), mat=GLOW)
def gems(name, c, mat=SHINY, n=6): m = Model(name, ao=.5); [m.cyl(.11 * k, .42 * k, (x, 0, z), c, top=.085 * k, n=6, bevel=0, r=(rx, 0, rz), mat=mat) or m.cyl(.085 * k, .12 * k, (x - math.sin(math.radians(rz)) * .42 * k, .41 * k, z + math.sin(math.radians(rx)) * .42 * k), c, top=.003, n=6, bevel=0, r=(rx, 0, rz), mat=mat) for x, z, k, rx, rz in ((0, 0, 1.3, 0, 0), (.15, .03, .95, 8, -26), (-.16, .04, 1.0, 6, 24), (.02, .15, .8, 28, -4), (.1, -.13, .8, -24, -14), (-.1, -.12, .75, -24, 14))[:n]]
def nugget(name, c, vein=None, seed=2): 
    m = Model(name, ao=.6); m.ball((.3, .26, .27), (0, .24, 0), c, lumps=.35, seed=seed, mat=SHINY); m.ball((.17, .15, .16), (.24, .13, .08), c, lumps=.35, seed=seed + 1, mat=SHINY)
    if vein: [m.ball(.075, (.25 * math.cos(a), .24 + .17 * math.sin(a * 1.7), .24 * math.sin(a)), vein, mat=METAL, lumps=.3) for a in [i * .9 for i in range(7)]]
nugget('flint', ('#4a3428', '#9a7a5c')); nugget('coal', ('#14161c', '#4a505c'), None, 7); nugget('gold', ('#9a968e', '#e8e2d6'), '#ffc22a'); gems('olivine', ('#4f7a1a', '#c0f04a')); gems('wadsleyite', ('#1a4ac8', '#6ac0ff'))
m = Model('ferropericlase', ao=.7); [m.box((s, s, s), (x, 0, z), ('#9a3a1a', '#f0803a'), bevel=.04, r=(0, t, 0), mat=SHINY) for x, z, s, t in ((0, 0, .44, 20), (.32, .08, .26, 50), (-.28, .12, .28, -10), (.02, .3, .2, 35))]
m = Model('liquid_iron', ao=.2); m.lathe([(0, 0), (.16, .03), (.26, .17), (.24, .32), (.12, .5), (.03, .66), (0, .7)], (0, 0, 0), ('#ff4a1a', '#ffc23a'), n=18, mat=GLOW); gems('iron_nickel', ('#8a94a4', '#eef2f8'), METAL)
# ---- life up on the ground and in old layers ----
m = Model('bone'); m.tube([(-.3, .06, 0), (.3, .06, 0)], .05, '#efe6d0'); [m.ball(.075, (x, .06 + .05 * k, 0), '#efe6d0') for x in (-.32, .32) for k in (-1, 1)]
m = Model('shellfossil', ground=False); P = [((.05 + .035 * t) * math.cos(t), (.05 + .035 * t) * math.sin(t), 0) for t in [i * .4 for i in range(26)]]; m.tube(P, [.02 + .0035 * i for i in range(26)], '#e8d0a0', n=7)
m = Model('worm'); m.tube([(-.3, .05, 0), (-.1, .16, 0), (.1, .06, 0), (.3, .12, 0)], [.03, .055, .055, .045], '#f09aa0', joint=sway(3)); m.eyes(.02, .16, .05, .015)
m = Model('hut'); m.box((1.5, .9, 1.2), (0, 0, 0), '#e8b06a', bevel=.05); m.roof((1.7, .7, 1.5), (0, .88, 0), '#c8482e', over=.05); m.box((.36, .6, .06), (.3, 0, .6), '#7a4a2a', bevel=.02); m.box((.36, .32, .06), (-.35, .36, .6), '#bfe8ff', bevel=.02, mat=WINDOW)
m = Model('crane'); [m.cyl(.06, 3.0, (x, 0, z), HAZARD, n=6) for x in (-.25, .25) for z in (-.25, .25)]; [m.box((.6, .06, .06), (0, .4 + i * .6, z), HAZARD, bevel=.01, r=(0, 0, 18 * (-1) ** i)) for i in range(5) for z in (-.25, .25)]; m.box((.2, .2, 3.2), (0, 3.0, 1.0), HAZARD, bevel=.04); m.box((.5, .4, .5), (0, 2.9, -.6), DARK, bevel=.05)
human('digger', '#c98a5a', '#2a1a14', '#f0a030', '#3f5a80', hat='helmet', hatc='#ffd02a', beard='#2a1a14', wide=1.15); human('digger2', '#8a5432', '#1c1210', '#4a9ad8', '#3f4a66', 'tail', hat='helmet', hatc='#f07a24')
m = Model('core', ground=False, ao=0); m.ball(1, (0, 0, 0), ('#ffb02a', '#fff4c0'), n=3, mat=GLOW); [m.ring(1.25 + .2 * i, .02, (0, 0, 0), '#ffe08a', r=(60 * i, 40 * i, 0), n=40, m=5, mat=GLOW, joint=rotor(0, 0, .4 * (1 if i % 2 else -1))) for i in range(3)]
m = Model('dynamite', ground=False); [m.cyl(.09, .6, (x, -.3, z), '#e0402e', n=12) for x, z in ((0, .08), (.09, -.06), (-.09, -.06))]; m.ring(.18, .03, (0, 0, 0), '#2a2420', r=(90, 0, 0), n=16, m=5); m.tube([(0, .3, 0), (.05, .42, 0), (0, .52, .04)], .015, '#c8b088', n=5); m.ball(.06, (0, .54, .04), '#ffe06a', mat=GLOW, n=1)
m = Model('puff', ground=False, ao=0); m.ball(.3, (0, 0, 0), '#ffffff', lumps=.15, mat=GLOW)
m = Model('land', ground=False, ao=0)
for i in range(16):
    a, b = [math.radians(-100 + j * 12.5) for j in (i, i + 1)]; q = lambda t, r: (-r * math.sin(t), -r * math.cos(t) * -1 * -1)
    for r0, r1, c in ((4.3, 5.2, '#6fa844'), (5.2, 44, '#5c943c')): m.poly([(r0 * math.sin(a), r0 * math.cos(a)), (r1 * math.sin(a), r1 * math.cos(a)), (r1 * math.sin(b), r1 * math.cos(b)), (r0 * math.sin(b), r0 * math.cos(b))][::-1], .3 if r1 < 9 else .2, (0, -.1, 0), c, r=(-90, 0, 0))
save(HERE + '/../assets/models.bin')
