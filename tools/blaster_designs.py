"""
Original high-detail weapon designs for Galactic Tycoon.

Each weapon is a list of shapes. tools/gen_meshes.py melts the solid shapes into one smooth
sculpted mesh (split by colour), and keeps glowing shapes (n=True) as normal Roblox parts.

Space: the grip sits at the origin, the barrel points along -Z, Y is up. Units are studs.
Shapes:  box / ball / wedge / cyl (Roblox cylinder, axis along X; use C() for one along Z)
Colour keys are in PALETTE. The key "Handle" is the grip the player holds: keep it as one
shape at the origin.
"""

PALETTE = {
    "Handle": (34, 32, 30),      # rubber grip
    "gun": (54, 57, 63),         # gunmetal
    "dark": (26, 27, 31),        # black parts
    "steel": (128, 132, 140),    # bare metal
    "white": (226, 226, 220),    # Legion white
    "orange": (214, 118, 38),    # Legion orange
    "blue": (60, 120, 200),      # Legion blue
    "black": (20, 19, 23),       # Eclipse black
    "crimson": (128, 22, 30),    # Eclipse crimson
    "void": (46, 32, 64),        # Voidsteel purple-black
    "gold": (206, 162, 58),      # Commander gold
    "brass": (176, 136, 70),     # brass bits
    "olive": (78, 84, 62),       # field green
    "rust": (140, 82, 44),       # ammo box / worn paint
}


def B(z, p, c="glow", r=None, **kw):
    return dict(s="box", z=list(z), p=list(p), c=c, r=r, **kw)


def BALL(d, p, c, **kw):
    return dict(s="ball", z=[d, d, d], p=list(p), c=c, **kw)


def W(z, p, c="glow", r=None, **kw):
    """WedgePart: tall at the back (+Z), sloping down to the front."""
    return dict(s="wedge", z=list(z), p=list(p), c=c, r=r, **kw)


def C(length, d, p, c="glow", axis="z", r=None, **kw):
    """Cylinder. axis z = along the barrel, y = upright, x = sideways."""
    if c in ("x", "y", "z"):
        c, axis = "glow", c
    rot = {"z": [0, 90, 0], "y": [0, 0, 90], "x": [0, 0, 0]}[axis]
    if r is not None:
        rot = r
    return dict(s="cyl", z=[length, d, d], p=list(p), c=c, r=rot, **kw)


def N(shape, color):
    """A glowing part (kept as a Neon part, not melted)."""
    shape = dict(shape)
    shape["n"] = True
    shape["glow"] = color
    return shape


def rings(c, d, y, z0, z1, count, x=0.0, thick=0.05):
    out = []
    for i in range(count):
        z = z0 + (z1 - z0) * i / max(count - 1, 1)
        out.append(C(thick, d, (x, y, z), c))
    return out


def grip(tilt=-12, size=(0.34, 0.95, 0.5)):
    return B(size, (0, 0, 0), "Handle", r=[tilt, 0, 0])


DESIGNS = {}

# 1. SR-2 Spacer Sidearm: compact service pistol with a side power cell ------------------
DESIGNS["Sidearm"] = dict(muzzle=(0, 0.46, -1.6), parts=[
    grip(),
    B((0.42, 0.5, 1.35), (0, 0.46, -0.35), "gun"),
    B((0.38, 0.2, 1.25), (0, 0.79, -0.38), "steel"),
    *[B((0.4, 0.05, 0.04), (0, 0.9, 0.05 + i * 0.07), "dark") for i in range(4)],
    C(0.55, 0.24, (0, 0.46, -1.2), "steel"),
    C(0.22, 0.36, (0, 0.46, -1.47), "dark"),
    *rings("dark", 0.3, 0.46, -1.0, -1.25, 2),
    B((0.1, 0.08, 0.55), (0, 0.06, -0.5), "gun"),
    B((0.1, 0.34, 0.08), (0, 0.2, -0.76), "gun"),
    B((0.06, 0.22, 0.06), (0, 0.2, -0.42), "dark"),
    B((0.14, 0.18, 0.12), (0, 0.86, 0.32), "dark"),
    B((0.3, 0.1, 0.1), (0, 0.93, 0.2), "dark"),
    B((0.06, 0.12, 0.08), (0, 0.93, -0.92), "dark"),
    C(0.6, 0.22, (0.25, 0.46, -0.4), "steel"),
    C(0.08, 0.26, (0.25, 0.46, -0.1), "dark"),
    C(0.08, 0.26, (0.25, 0.46, -0.7), "dark"),
    N(C(0.42, 0.12, (0.33, 0.46, -0.4), "x"), (80, 170, 255)),
    B((0.38, 0.14, 0.52), (0, -0.56, 0.12), "gun", r=[-12, 0, 0]),
])

# 2. LC-9 Legion Carbine: white and orange trooper carbine with a short scope -----------------
DESIGNS["LegionCarbine"] = dict(muzzle=(0, 0.45, -3.5), parts=[
    grip(),
    B((0.46, 0.56, 1.9), (0, 0.45, -0.45), "white"),
    B((0.48, 0.14, 0.9), (0, 0.66, -0.3), "orange"),
    B((0.48, 0.2, 0.5), (0, 0.24, -1.1), "gun"),
    C(1.3, 0.44, (0, 0.45, -1.95), "gun"),
    *[B((0.08, 0.2, 0.18), (0.22, 0.45, -1.5 - i * 0.28), "dark") for i in range(4)],
    *[B((0.08, 0.2, 0.18), (-0.22, 0.45, -1.5 - i * 0.28), "dark") for i in range(4)],
    C(0.75, 0.22, (0, 0.45, -2.95), "steel"),
    C(0.3, 0.34, (0, 0.45, -3.35), "dark"),
    B((0.3, 0.06, 0.3), (0, 0.45, -3.35), "steel"),
    C(0.95, 0.28, (0, 1.02, -0.5), "dark"),
    C(0.12, 0.34, (0, 1.02, -1.0), "gun"),
    C(0.12, 0.34, (0, 1.02, 0.0), "gun"),
    B((0.12, 0.26, 0.14), (0, 0.8, -0.2), "dark"),
    B((0.12, 0.26, 0.14), (0, 0.8, -0.8), "dark"),
    N(C(0.03, 0.22, (0, 1.02, -1.07)), (80, 170, 255)),
    W((0.34, 0.6, 1.2), (0, 0.36, 1.0), "white", r=[0, 180, 0]),
    B((0.36, 0.66, 0.14), (0, 0.3, 1.64), "dark"),
    B((0.32, 0.65, 0.36), (0, -0.1, -0.95), "dark", r=[-12, 0, 0]),
    B((0.1, 0.08, 0.5), (0, 0.08, -0.45), "gun"),
    C(0.7, 0.18, (0.27, 0.42, -0.45), "steel"),
    N(C(0.5, 0.1, (0.34, 0.42, -0.45), "z"), (80, 170, 255)),
])

# 3. LR-14 Legion Longrifle: long-range rifle with a big scope and bipod ------------------------
DESIGNS["LegionLongrifle"] = dict(muzzle=(0, 0.46, -5.0), parts=[
    grip(),
    B((0.46, 0.62, 2.4), (0, 0.45, -0.6), "white"),
    B((0.48, 0.14, 1.9), (0, 0.69, -0.6), "blue"),
    C(1.7, 0.4, (0, 0.46, -2.65), "gun"),
    *rings("steel", 0.46, 0.46, -2.0, -3.3, 4, thick=0.08),
    C(1.3, 0.2, (0, 0.46, -4.1), "steel"),
    C(0.45, 0.34, (0, 0.46, -4.75), "dark"),
    *[B((0.36, 0.05, 0.05), (0, 0.46, -4.65 - i * 0.12), "steel") for i in range(3)],
    C(1.7, 0.38, (0, 1.12, -0.6), "dark"),
    C(0.35, 0.48, (0, 1.12, -1.5), "dark"),
    C(0.3, 0.44, (0, 1.12, 0.3), "dark"),
    C(0.16, 0.2, (0.24, 1.12, -0.6), "steel", axis="x"),
    N(C(0.03, 0.4, (0, 1.12, -1.68)), (120, 200, 255)),
    B((0.14, 0.34, 0.16), (0, 0.84, -0.2), "dark"),
    B((0.14, 0.34, 0.16), (0, 0.84, -1.0), "dark"),
    W((0.36, 0.7, 1.6), (0, 0.33, 1.3), "white", r=[0, 180, 0]),
    B((0.38, 0.76, 0.16), (0, 0.24, 2.1), "dark"),
    B((0.2, 0.18, 0.5), (0, 0.72, 1.0), "dark"),
    B((0.09, 0.95, 0.09), (0.2, -0.05, -3.2), "dark", r=[-20, 0, 14]),
    B((0.09, 0.95, 0.09), (-0.2, -0.05, -3.2), "dark", r=[-20, 0, -14]),
    B((0.32, 0.6, 0.36), (0, -0.1, -1.0), "dark", r=[-10, 0, 0]),
    B((0.1, 0.08, 0.5), (0, 0.08, -0.45), "gun"),
])

# 4. DX-4 Dominion Blaster: black compact with a finned barrel and folding stock ----------------
DESIGNS["DominionBlaster"] = dict(muzzle=(0, 0.46, -2.7), parts=[
    grip(),
    C(2.3, 0.46, (0, 0.46, -1.1), "dark"),
    *[B((0.6, 0.06, 0.12), (0, 0.46, -0.9 - i * 0.22), "steel") for i in range(6)],
    *[B((0.06, 0.6, 0.12), (0, 0.46, -0.9 - i * 0.22), "steel") for i in range(6)],
    C(0.3, 0.52, (0, 0.46, -2.4), "gun"),
    C(0.12, 0.3, (0, 0.46, -2.6), "steel"),
    B((0.28, 0.6, 0.26), (0, 0.0, -0.9), "gun", r=[-10, 0, 0]),
    C(1.0, 0.22, (0, 0.86, -0.6), "gun"),
    C(0.14, 0.28, (0, 0.86, -1.1), "dark"),
    N(C(0.03, 0.18, (0, 0.86, -1.18)), (255, 70, 60)),
    B((0.1, 0.22, 0.12), (0, 0.7, -0.25), "dark"),
    B((0.06, 0.06, 1.2), (0.17, 0.5, 0.8), "steel"),
    B((0.06, 0.06, 1.2), (-0.17, 0.5, 0.8), "steel"),
    B((0.44, 0.34, 0.1), (0, 0.48, 1.4), "steel"),
    C(0.55, 0.2, (-0.27, 0.44, -0.3), "steel"),
    B((0.08, 0.08, 0.45), (0, 0.06, -0.4), "dark"),
    BALL(0.12, (0.22, 0.6, -0.05), "steel"),
])

# 5. Hailfire Repeater: heavy repeater with a drum, carry handle and bipod ------------------------
DESIGNS["HailfireRepeater"] = dict(muzzle=(0, 0.48, -3.6), parts=[
    grip(),
    B((0.56, 0.7, 2.4), (0, 0.48, -0.7), "olive"),
    B((0.58, 0.12, 2.0), (0, 0.86, -0.7), "gun"),
    C(1.5, 0.5, (0, 0.48, -2.5), "dark"),
    *[B((0.52, 0.06, 0.14), (0, 0.74, -1.9 - i * 0.25), "steel") for i in range(5)],
    N(B((0.3, 0.04, 1.0), (0, 0.76, -2.4)), (255, 90, 60)),
    C(0.45, 0.32, (0, 0.48, -3.35), "steel"),
    C(0.12, 0.4, (0, 0.48, -3.55), "dark"),
    C(0.55, 1.0, (0, -0.2, -1.1), "steel", axis="x"),
    C(0.58, 0.55, (0, -0.2, -1.1), "dark", axis="x"),
    BALL(0.14, (0.3, -0.2, -1.1), "brass"),
    B((0.14, 0.16, 1.1), (0, 1.15, -0.6), "dark"),
    B((0.14, 0.36, 0.14), (0, 0.97, -0.1), "dark"),
    B((0.14, 0.36, 0.14), (0, 0.97, -1.1), "dark"),
    W((0.42, 0.64, 1.1), (0, 0.36, 0.95), "olive", r=[0, 180, 0]),
    B((0.44, 0.7, 0.14), (0, 0.28, 1.52), "dark"),
    B((0.09, 0.85, 0.09), (0.22, -0.02, -2.9), "dark", r=[-25, 0, 18]),
    B((0.09, 0.85, 0.09), (-0.22, -0.02, -2.9), "dark", r=[-25, 0, -18]),
    *[BALL(0.07, (0.28, 0.48, -0.2 - i * 0.4), "steel") for i in range(4)],
])

# 6. Eclipse Pulse Rifle: angular black rifle with crimson plates and twin emitter prongs ---------
DESIGNS["EclipsePulse"] = dict(muzzle=(0, 0.48, -3.6), parts=[
    grip(),
    B((0.46, 0.62, 2.4), (0, 0.5, -0.7), "black"),
    W((0.46, 0.36, 0.9), (0, 0.97, 0.1), "black"),
    W((0.46, 0.5, 1.0), (0, 0.5, -2.4), "black", r=[0, 180, 0]),
    B((0.5, 0.14, 0.9), (0, 0.55, -1.6), "crimson"),
    B((0.14, 0.16, 1.1), (0.21, 0.42, -3.0), "crimson"),
    B((0.14, 0.16, 1.1), (-0.21, 0.42, -3.0), "crimson"),
    C(0.8, 0.22, (0, 0.46, -2.7), "steel"),
    N(C(0.06, 0.26, (0, 0.46, -3.05)), (255, 30, 40)),
    N(B((0.48, 0.06, 2.0), (0, 0.82, -0.7)), (255, 30, 40)),
    W((0.38, 0.64, 1.3), (0, 0.32, 1.1), "black", r=[0, 180, 0]),
    B((0.4, 0.68, 0.12), (0, 0.27, 1.75), "crimson"),
    B((0.3, 0.62, 0.34), (0, -0.1, -1.0), "crimson", r=[-10, 0, 0]),
    B((0.1, 0.08, 0.5), (0, 0.08, -0.45), "black"),
    C(0.7, 0.2, (0, 1.12, -0.6), "black"),
    B((0.1, 0.18, 0.1), (0, 0.97, -0.6), "black"),
    N(B((0.05, 0.3, 0.05), (0.25, 0.5, -0.3)), (255, 30, 40)),
])

# 7. Ravager Scattergun: double-barrel close-range blaster with a pump grip ------------------------
DESIGNS["RavagerScatter"] = dict(muzzle=(0, 0.55, -2.8), parts=[
    grip(),
    B((0.66, 0.62, 1.6), (0, 0.52, -0.6), "black"),
    C(1.5, 0.36, (0.17, 0.57, -2.05), "steel"),
    C(1.5, 0.36, (-0.17, 0.57, -2.05), "steel"),
    C(0.14, 0.46, (0.17, 0.57, -2.75), "dark"),
    C(0.14, 0.46, (-0.17, 0.57, -2.75), "dark"),
    B((0.7, 0.34, 0.8), (0, 0.22, -1.75), "crimson"),
    *[B((0.72, 0.05, 0.08), (0, 0.4, -1.45 - i * 0.15), "dark") for i in range(5)],
    N(B((0.05, 0.5, 0.05), (0.34, 0.55, -0.9)), (255, 60, 30)),
    N(B((0.05, 0.5, 0.05), (-0.34, 0.55, -0.9)), (255, 60, 30)),
    W((0.42, 0.62, 1.2), (0, 0.36, 0.8), "rust", r=[0, 180, 0]),
    B((0.44, 0.68, 0.14), (0, 0.3, 1.42), "dark"),
    B((0.22, 0.14, 0.22), (0, 0.88, -0.3), "dark"),
    B((0.1, 0.08, 0.5), (0, 0.08, -0.45), "dark"),
    *[BALL(0.08, (0.34, 0.75, -0.2 - i * 0.35), "brass") for i in range(3)],
])

# 8. Nightfang Pistol: sleek Voidsteel pistol with a fang blade under the barrel -------------------
DESIGNS["Nightfang"] = dict(muzzle=(0, 0.44, -1.95), parts=[
    grip(),
    B((0.4, 0.52, 1.5), (0, 0.44, -0.45), "void"),
    W((0.4, 0.32, 0.7), (0, 0.84, 0.05), "void"),
    W((0.14, 0.5, 1.2), (0, 0.05, -1.35), "steel", r=[180, 0, 0]),
    C(0.5, 0.22, (0, 0.44, -1.5), "steel"),
    C(0.12, 0.32, (0, 0.44, -1.8), "void"),
    N(C(0.04, 0.22, (0, 0.44, -1.88)), (190, 110, 255)),
    N(B((0.42, 0.05, 1.3), (0, 0.71, -0.45)), (190, 110, 255)),
    B((0.44, 0.16, 0.16), (0, 0.44, 0.35), "steel"),
    N(B((0.05, 0.05, 0.45), (0.21, 0.3, -0.3)), (190, 110, 255)),
    N(B((0.05, 0.05, 0.45), (-0.21, 0.3, -0.3)), (190, 110, 255)),
    B((0.1, 0.08, 0.5), (0, 0.06, -0.45), "void"),
])

# 9. Starbreaker Heavy: shoulder launcher with glowing coils and a top sight ------------------------
DESIGNS["Starbreaker"] = dict(muzzle=(0, 0.62, -3.3), parts=[
    grip(),
    C(3.3, 0.76, (0, 0.62, -0.9), "void"),
    C(0.45, 0.94, (0, 0.62, -2.6), "steel"),
    C(0.16, 0.96, (0, 0.62, -2.1), "dark"),
    C(0.42, 0.86, (0, 0.62, 0.85), "dark"),
    N(C(0.1, 0.82, (0, 0.62, -1.7)), (200, 120, 255)),
    N(C(0.1, 0.82, (0, 0.62, -1.3)), (200, 120, 255)),
    N(C(0.1, 0.82, (0, 0.62, -0.9)), (200, 120, 255)),
    B((0.32, 0.56, 0.42), (0, 1.12, -0.2), "dark"),
    B((0.32, 0.42, 0.4), (0, 1.3, -1.8), "dark"),
    N(B((0.1, 0.1, 0.12), (0, 1.46, -1.8)), (190, 110, 255)),
    B((0.3, 0.8, 0.34), (0, -0.05, -1.5), "dark", r=[-15, 0, 0]),
    B((0.5, 0.5, 0.6), (0.48, 0.6, -0.3), "steel"),
    *[BALL(0.09, (0.4, 0.62, -0.2 - i * 0.5), "steel") for i in range(4)],
])

# 10. Commander Sidearm: gold-plated officer pistol ---------------------------------------------------
DESIGNS["CommanderSidearm"] = dict(muzzle=(0, 0.46, -1.8), parts=[
    grip(),
    B((0.42, 0.52, 1.6), (0, 0.46, -0.45), "gold"),
    B((0.38, 0.16, 1.45), (0, 0.78, -0.45), "brass"),
    C(0.5, 0.26, (0, 0.46, -1.45), "brass"),
    C(0.14, 0.36, (0, 0.46, -1.7), "gold"),
    N(B((0.06, 0.08, 1.2), (0.22, 0.48, -0.5)), (255, 230, 140)),
    N(B((0.06, 0.08, 1.2), (-0.22, 0.48, -0.5)), (255, 230, 140)),
    B((0.38, 0.14, 0.52), (0, -0.56, 0.12), "gold", r=[-12, 0, 0]),
    B((0.1, 0.08, 0.5), (0, 0.06, -0.45), "gold"),
    B((0.24, 0.12, 0.1), (0, 0.9, 0.12), "dark"),
    *[BALL(0.07, (0.22, 0.6, -0.1 - i * 0.35), "brass") for i in range(3)],
])

# 11. Tempest Rotary Cannon: six barrels in a drum, ammo box, top handle ------------------------------
_barrels = []
for i in range(6):
    import math
    a = i * math.pi / 3
    _barrels.append(C(2.9, 0.2, (math.cos(a) * 0.27, 0.22 + math.sin(a) * 0.27, -2.2), "steel"))
DESIGNS["RotaryCannon"] = dict(muzzle=(0, 0.22, -3.7), spin=True, parts=[
    grip(),
    B((1.0, 1.0, 1.6), (0, 0.3, 0.1), "gun"),
    W((1.0, 0.42, 0.8), (0, 1.0, 0.45), "gun"),
    B((0.66, 0.76, 1.1), (0.82, 0.15, 0.5), "rust"),
    B((0.68, 0.12, 1.12), (0.82, 0.56, 0.5), "dark"),
    *[B((0.1, 0.1, 0.1), (0.82 + dx, 0.1, 0.5 + dz), "steel") for dx in (-0.25, 0.25) for dz in (-0.4, 0.4)],
    C(0.4, 0.92, (0, 0.22, -0.9), "steel"),
    C(0.12, 0.98, (0, 0.22, -1.5), "dark"),
    C(0.12, 0.98, (0, 0.22, -2.6), "dark"),
    C(0.3, 0.9, (0, 0.22, -3.45), "steel"),
    *_barrels,
    C(3.0, 0.24, (0, 0.22, -2.2), "dark"),
    N(C(0.06, 0.94, (0, 0.22, -0.68)), (255, 140, 50)),
    B((0.14, 0.14, 1.5), (0, 1.33, -0.3), "dark"),
    B((0.14, 0.42, 0.14), (0, 1.12, 0.35), "dark"),
    B((0.14, 0.42, 0.14), (0, 1.12, -0.95), "dark"),
    C(0.8, 0.22, (0.55, -0.25, 0.1), "steel"),
    *[B((1.02, 0.05, 0.1), (0, 0.6, -0.3 + i * 0.2), "dark") for i in range(4)],
])

# 12. Plasma Sword: hilt with emitter shroud, grip ridges and a guard (the blade stays glowing parts)
DESIGNS["PlasmaSword"] = dict(muzzle=(0, 0, 0), sword=True, parts=[
    dict(s="cyl", z=[1.1, 0.3, 0.3], p=[0, 0, 0], c="Handle", r=[0, 0, 90]),
    *[C(0.05, 0.34, (0, -0.4 + i * 0.16, 0), "dark", axis="y") for i in range(6)],
    C(0.18, 0.38, (0, 0.62, 0), "dark", axis="y"),
    C(0.32, 0.42, (0, 0.85, 0), "steel", axis="y"),
    C(0.08, 0.48, (0, 1.03, 0), "dark", axis="y"),
    C(0.22, 0.38, (0, -0.65, 0), "dark", axis="y"),
    BALL(0.3, (0, -0.8, 0), "steel"),
    B((0.08, 0.5, 0.12), (0.18, 0.1, 0), "steel"),
    B((0.24, 0.1, 0.1), (0.24, 0.85, 0), "steel"),
    N(B((0.08, 0.08, 0.08), (0, 0.3, -0.17)), (60, 220, 255)),
    N(B((0.18, 4.2, 0.18), (0, 3.15, 0)), (220, 255, 255)),
    N(dict(B((0.34, 4.3, 0.34), (0, 3.15, 0)), t=0.45), (60, 220, 255)),
])


# ---------------------------------------------------------------- carved details
# Shapes with cut=True are carved OUT of the mesh: vents, panel grooves, lightening holes.
def CUT(shape):
    shape = dict(shape)
    shape["cut"] = True
    shape["c"] = "cut"
    return shape


def side_slots(hw, y, z0, z1, n, h=0.14, w=0.07, depth=0.05):
    """Vent slots on both sides of a part whose half-width is hw."""
    out = []
    for i in range(n):
        z = z0 + (z1 - z0) * i / max(n - 1, 1)
        for sx in (1, -1):
            out.append(CUT(B((depth * 2, h, w), (sx * hw, y, z))))
    return out


def side_groove(hw, y, z0, z1, h=0.035, depth=0.03):
    """A long panel line along both sides."""
    return [CUT(B((depth * 2, h, abs(z1 - z0)), (sx * hw, y, (z0 + z1) / 2))) for sx in (1, -1)]


def top_slots(y, z0, z1, n, wx=0.24, w=0.06, depth=0.04):
    out = []
    for i in range(n):
        z = z0 + (z1 - z0) * i / max(n - 1, 1)
        out.append(CUT(B((wx, depth * 2, w), (0, y, z))))
    return out


def hole_x(d, p, length=1.0):
    """A hole straight through, side to side (for stocks and frames)."""
    return CUT(C(length, d, p, "cut", axis="x"))


def bore(d, p, length=0.4):
    """The hole in the end of a barrel."""
    return CUT(C(length, d, p, "cut", axis="z"))


def grip_grooves(n=5, tilt=-12):
    """Finger grooves across the front of the grip."""
    import math
    out = []
    t = math.radians(tilt)
    for i in range(n):
        y = -0.36 + i * 0.16
        z = -0.25
        # follow the grip's tilt
        yy, zz = y * math.cos(t) - z * math.sin(t), y * math.sin(t) + z * math.cos(t)
        out.append(CUT(B((0.5, 0.04, 0.06), (0, yy, zz), r=[tilt, 0, 0])))
    return out


EXTRA = {
    "Sidearm": [*side_groove(0.21, 0.34, -0.95, 0.25), *side_slots(0.19, 0.79, -0.95, -0.55, 4, h=0.1, w=0.05),
                bore(0.14, (0, 0.46, -1.6)), *grip_grooves()],
    "LegionCarbine": [*side_groove(0.23, 0.55, -1.3, 0.4), *side_groove(0.23, 0.3, -1.3, -0.6),
                      hole_x(0.26, (0, 0.24, 1.0)), bore(0.14, (0, 0.45, -3.5)), *grip_grooves(),
                      *top_slots(0.73, -1.2, -0.75, 4)],
    "LegionLongrifle": [*side_groove(0.23, 0.55, -1.7, 0.5), *side_slots(0.2, 0.46, -2.1, -3.2, 6, h=0.1, w=0.08),
                        hole_x(0.3, (0, 0.22, 1.25)), bore(0.12, (0, 0.46, -5.0)), *grip_grooves()],
    "DominionBlaster": [bore(0.2, (0, 0.46, -2.75)), *side_groove(0.23, 0.32, -2.2, 0.0),
                        CUT(B((0.3, 0.22, 0.9), (0, 0.48, 0.8))), *grip_grooves()],
    "HailfireRepeater": [*side_slots(0.28, 0.48, -1.6, 0.2, 7, h=0.22, w=0.08), *side_groove(0.28, 0.25, -1.8, 0.4),
                         hole_x(0.3, (0, 0.24, 1.05)), bore(0.22, (0, 0.48, -3.6)), *grip_grooves(),
                         *[CUT(C(0.7, 0.12, (0, -0.2 + 0.3 * math.sin(a), -1.1 + 0.3 * math.cos(a)), "cut", axis="x"))
                           for a in [i * math.pi / 3 for i in range(6)]]],
    "EclipsePulse": [*side_groove(0.23, 0.62, -1.8, 0.4), *side_slots(0.23, 0.35, -1.9, -1.2, 4, h=0.1, w=0.1),
                     hole_x(0.24, (0, 0.2, 1.15)), *grip_grooves()],
    "RavagerScatter": [bore(0.24, (0.17, 0.57, -2.85)), bore(0.24, (-0.17, 0.57, -2.85)),
                       *side_groove(0.33, 0.7, -1.3, 0.1), *side_groove(0.33, 0.36, -1.3, 0.1), *grip_grooves()],
    "Nightfang": [*side_groove(0.2, 0.55, -1.1, 0.25), bore(0.12, (0, 0.44, -1.95)), *grip_grooves(),
                  *side_slots(0.2, 0.3, -1.0, -0.7, 3, h=0.08, w=0.06)],
    "Starbreaker": [bore(0.6, (0, 0.62, -3.0), 1.0), bore(0.5, (0, 0.62, 1.3), 0.6),
                    *[CUT(B((0.9, 0.05, 0.12), (0, 0.62, -0.3 + i * 0.25))) for i in range(4)], *grip_grooves()],
    "CommanderSidearm": [*side_groove(0.21, 0.32, -1.1, 0.25), *top_slots(0.86, -1.0, -0.4, 5, wx=0.3),
                         bore(0.16, (0, 0.46, -1.8)), *grip_grooves()],
    "RotaryCannon": [*side_slots(0.5, 0.3, -0.5, 0.6, 5, h=0.5, w=0.1, depth=0.06),
                     *[bore(0.12, (math.cos(i * math.pi / 3) * 0.27, 0.22 + math.sin(i * math.pi / 3) * 0.27, -3.65), 0.3)
                       for i in range(6)]],
    "PlasmaSword": [*[CUT(C(0.05, 0.5, (0, 0.85 + dy, 0), "cut", axis="y")) for dy in (-0.08, 0.08)]],
}
import math  # noqa: E402
for _k, _extra in EXTRA.items():
    DESIGNS[_k]["parts"] += _extra
