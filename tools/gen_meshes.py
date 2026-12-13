"""
Sculpts the weapon designs in tools/blaster_designs.py into smooth, high-detail meshes.

Every solid shape becomes a signed distance field. The fields are melted together with a
small smooth blend (so joints get welded fillets instead of hard seams, but edges stay
crisp), the surface is pulled out with marching cubes, lightly smoothed and simplified.
Glowing shapes stay normal Neon parts so they can glow.

Outputs
  meshes/GalacticBlasters.glb     one file to import into Roblox Studio (3D Importer).
                                  Put the imported model in ReplicatedStorage.
  src/shared/BlasterMeshes.luau   where the glowing parts and muzzle go on each mesh

Run:  python3 tools/gen_meshes.py              (all)
      python3 tools/gen_meshes.py Sidearm      (only that one, for a quick look)
"""
import json, math, os, struct, sys
import numpy as np
from skimage.measure import marching_cubes
import pyfqmr

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from blaster_designs import DESIGNS, PALETTE  # noqa: E402

STYLE = dict(blend=0.035, bevel=0.032, cells=420, tris=17000, smooth=2)
MAX_PER_PIECE = 19500  # Roblox MeshPart limit is 20,000 triangles

def rot_matrix(r):
    if not r:
        return np.eye(3)
    x, y, z = (math.radians(a) for a in r)
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return rx @ ry @ rz  # same order as Roblox CFrame.Angles / three.js 'XYZ'


def sdf(prim, pts, bevel):
    """Signed distance from pts (N,3) to one prim. Negative inside."""
    R = rot_matrix(prim.get("r"))
    q = (pts - np.array(prim["p"])) @ R
    sx, sy, sz = prim["z"]
    s = prim["s"]
    if s == "ball":
        r = np.maximum(np.array([sx, sy, sz]) / 2, 1e-4)
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / (r * r), axis=1)
        return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
    if s in ("box", "wedge"):
        h = np.array([sx, sy, sz]) / 2
        rr = min(bevel, h.min() * 0.45)
        d = np.abs(q) - (h - rr)
        box = np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(axis=1), 0) - rr
        if s == "box":
            return box
        # WedgePart: tall at the back (+Z), sloping down to the front (-Z)
        n = np.array([0, 1 / h[1], -1 / h[2]])
        plane = (q @ n) / np.linalg.norm(n)
        return np.maximum(box, plane)
    if s == "cyl":  # Roblox cylinder: axis along X, radius from the smaller of Y/Z
        rad = min(sy, sz) / 2
        hh = sx / 2
        rr = min(bevel, rad * 0.45, hh * 0.45)
        a = np.sqrt(q[:, 1] ** 2 + q[:, 2] ** 2) - (rad - rr)
        b = np.abs(q[:, 0]) - (hh - rr)
    elif s == "ecyl":  # SpecialMesh cylinder: axis along Y, oval cross-section
        rx, rz = sx / 2, sz / 2
        hh = sy / 2
        m = min(rx, rz)
        rr = min(bevel, m * 0.45, hh * 0.45)
        e = np.sqrt((q[:, 0] / rx) ** 2 + (q[:, 2] / rz) ** 2)
        a = (e - 1) * m + rr
        b = np.abs(q[:, 1]) - (hh - rr)
    else:
        return np.full(len(pts), 1e3)
    d = np.stack([a, b], axis=1)
    return np.minimum(d.max(axis=1), 0) + np.linalg.norm(np.maximum(d, 0), axis=1) - rr


def prim_aabb(prim):
    R = rot_matrix(prim.get("r"))
    h = np.array(prim["z"]) / 2
    if prim["s"] == "cyl":
        rad = min(prim["z"][1], prim["z"][2]) / 2
        h = np.array([h[0], rad, rad])
    ext = np.abs(R) @ h
    c = np.array(prim["p"])
    return c - ext, c + ext


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def is_solid(prim, kind="Blaster"):
    return not (prim.get("n") or prim.get("t") or prim.get("cut"))


def sculpt(prims, style, kind):
    solids = [p for p in prims if is_solid(p, kind)]
    if not solids:
        return None
    k, bevel = style["blend"], style["bevel"]
    lo = np.min([prim_aabb(p)[0] for p in solids], axis=0) - k - 0.05
    hi = np.max([prim_aabb(p)[1] for p in solids], axis=0) + k + 0.05
    lo, hi = lo - style.get("kmax", 0), hi + style.get("kmax", 0)
    vox = (hi - lo).max() / style["cells"]
    shape = np.ceil((hi - lo) / vox).astype(int) + 1
    axes = [lo[i] + np.arange(shape[i]) * vox for i in range(3)]
    cap = 4 * vox + 2 * max(k, style.get("kmax", 0))
    field = np.full(shape, cap, dtype=np.float32)
    owner = np.full(shape, -1, dtype=np.int32)
    best = np.full(shape, cap, dtype=np.float32)
    margin = max(k, style.get("kmax", 0)) + 3 * vox
    for idx, p in enumerate(solids):
        a, b = prim_aabb(p)
        i0 = np.clip(np.floor((a - margin - lo) / vox).astype(int), 0, shape - 1)
        i1 = np.clip(np.ceil((b + margin - lo) / vox).astype(int) + 1, 0, shape)
        sl = tuple(slice(i0[i], i1[i]) for i in range(3))
        gx, gy, gz = np.meshgrid(axes[0][sl[0]], axes[1][sl[1]], axes[2][sl[2]], indexing="ij")
        pts = np.stack([gx.ravel(), gy.ravel(), gz.ravel()], axis=1)
        d = sdf(p, pts, bevel).reshape(gx.shape).astype(np.float32)
        # big shapes melt into each other more than small details do
        kp = k if not style.get("kmax") else float(np.clip(min(p["z"]) * 0.45, k, style["kmax"]))
        field[sl] = smin(field[sl], d, kp)
        closer = d < best[sl]
        best[sl] = np.where(closer, d, best[sl])
        owner[sl] = np.where(closer, idx, owner[sl])
    # carved details: vents, panel grooves and lightening holes are cut out of the surface
    for p in [q for q in prims if q.get("cut")]:
        a, b = prim_aabb(p)
        i0 = np.clip(np.floor((a - margin - lo) / vox).astype(int), 0, shape - 1)
        i1 = np.clip(np.ceil((b + margin - lo) / vox).astype(int) + 1, 0, shape)
        sl = tuple(slice(i0[i], i1[i]) for i in range(3))
        gx, gy, gz = np.meshgrid(axes[0][sl[0]], axes[1][sl[1]], axes[2][sl[2]], indexing="ij")
        pts = np.stack([gx.ravel(), gy.ravel(), gz.ravel()], axis=1)
        d = sdf(p, pts, bevel * 0.5).reshape(gx.shape).astype(np.float32)
        field[sl] = -smin(-field[sl], d, k * 0.5)
    field = np.pad(field, 1, constant_values=cap)
    owner = np.pad(owner, 1, constant_values=-1)
    lo = lo - vox
    verts, faces, _, _ = marching_cubes(field, 0.0, spacing=(vox, vox, vox))
    verts = verts + lo
    faces = np.ascontiguousarray(faces)  # skimage already winds these facing outward for this field

    # Colour each triangle by the shape it is closest to (sampled at its centre)
    cent = verts[faces].mean(axis=1)
    gi = np.clip(np.round((cent - lo) / vox).astype(int), 0, np.array(field.shape) - 1)
    o = owner[gi[:, 0], gi[:, 1], gi[:, 2]]
    # cells right on the surface may be unowned; fall back to exact nearest shape
    miss = np.where(o < 0)[0]
    if len(miss):
        ds = np.stack([sdf(p, cent[miss], bevel) for p in solids], axis=1)
        o[miss] = ds.argmin(axis=1)
    keys = np.array([solids[i]["c"] for i in o])
    return verts, faces, keys


def taubin(verts, faces, iters, lam=0.5, mu=-0.53):
    """Gently smooths away the little ridges left by the grid, without shrinking."""
    from scipy.sparse import coo_matrix
    n = len(verts)
    i = np.concatenate([faces[:, 0], faces[:, 1], faces[:, 2], faces[:, 1], faces[:, 2], faces[:, 0]])
    j = np.concatenate([faces[:, 1], faces[:, 2], faces[:, 0], faces[:, 0], faces[:, 1], faces[:, 2]])
    A = coo_matrix((np.ones(len(i)), (i, j)), shape=(n, n)).tocsr()
    A.data[:] = 1
    deg = np.asarray(A.sum(axis=1)).ravel()[:, None]
    v = verts.astype(np.float64)
    for _ in range(iters):
        for f in (lam, mu):
            v = v + f * (A @ v / np.maximum(deg, 1) - v)
    return v


def simplify_group(verts, faces, target):
    if len(faces) <= target:
        return verts, faces
    s = pyfqmr.Simplify()
    s.setMesh(verts, faces)
    # the borders are where colours meet: keep them so the pieces still fit
    s.simplify_mesh(target_count=int(target), aggressiveness=5, preserve_border=True, verbose=0)
    v, f, _ = s.getMesh()
    return v, f


def compact(verts, faces):
    used = np.unique(faces)
    remap = np.full(len(verts), -1)
    remap[used] = np.arange(len(used))
    return verts[used], remap[faces]


def normals(verts, faces):
    n = np.zeros_like(verts)
    fn = np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]])
    for i in range(3):
        np.add.at(n, faces[:, i], fn)
    ln = np.linalg.norm(n, axis=1, keepdims=True)
    return n / np.maximum(ln, 1e-12)


def build_pieces(prims, style, kind):
    out = sculpt(prims, style, kind)
    if out is None:
        return []
    verts, faces, keys = out
    if style.get("smooth"):
        verts = taubin(verts, faces, style["smooth"])
    total = len(faces)
    pieces = []
    for key in sorted(set(keys)):
        f = faces[keys == key]
        v, f = compact(verts, f)
        share = len(f) / total
        target = min(MAX_PER_PIECE, max(300, style["tris"] * share))
        v, f = simplify_group(v.astype(np.float64), f.astype(np.int32), target)
        if len(f) == 0:
            continue
        pieces.append(dict(key=key, v=np.asarray(v, np.float32), f=np.asarray(f, np.uint32)))
    return pieces


# ---------------------------------------------------------------- weapons
def spin_split(gid, design):
    """For the rotary cannon, the barrel drum is its own mesh so it can spin."""
    static, spin = [], []
    for p in design["parts"]:
        if design.get("spin") and p["s"] == "cyl" and p["p"][2] < -0.6 and is_solid(p):
            q = dict(p)
            q["c"] = "Spin_" + p["c"]
            spin.append(q)
        else:
            static.append(p)
    return static, spin


def box_uvs(v, n):
    """Box-projected UVs so Roblox's material textures (metal grain, scratches) wrap the mesh."""
    a = np.abs(n).argmax(axis=1)
    uv = np.where(a[:, None] == 0, v[:, [2, 1]], np.where(a[:, None] == 1, v[:, [0, 2]], v[:, [0, 1]]))
    return (uv * 1.5).astype(np.float32)


def write_glb(path, models):
    """models: list of (name, pieces). One node per weapon, one child mesh per colour key."""
    bin_chunks, views, accessors, meshes, nodes, materials = [], [], [], [], [], []
    mat_index = {}
    offset = 0

    def add_view(data, target):
        nonlocal offset
        pad = (-len(data)) % 4
        bin_chunks.append(data + b"\x00" * pad)
        views.append(dict(buffer=0, byteOffset=offset, byteLength=len(data), target=target))
        offset += len(data) + pad
        return len(views) - 1

    def material(key):
        base = key.replace("Spin_", "")
        if base not in mat_index:
            r, g, b = PALETTE[base]
            metal = 0.2 if base in ("Handle", "white", "orange", "blue", "olive", "crimson") else 0.85
            materials.append(dict(name=base, pbrMetallicRoughness=dict(
                baseColorFactor=[(r / 255) ** 2.2, (g / 255) ** 2.2, (b / 255) ** 2.2, 1],
                metallicFactor=metal, roughnessFactor=0.55)))
            mat_index[base] = len(materials) - 1
        return mat_index[base]

    roots = []
    for name, pieces in models:
        kids = []
        for pc in pieces:
            v, f = pc["v"], pc["f"]
            n = normals(v.astype(np.float64), f.astype(np.int64)).astype(np.float32)
            uv = box_uvs(v, n)
            pv, nv, tv = add_view(v.tobytes(), 34962), add_view(n.tobytes(), 34962), add_view(uv.tobytes(), 34962)
            iv = add_view(f.astype(np.uint32).tobytes(), 34963)
            accessors += [
                dict(bufferView=pv, componentType=5126, count=len(v), type="VEC3",
                     min=v.min(axis=0).tolist(), max=v.max(axis=0).tolist()),
                dict(bufferView=nv, componentType=5126, count=len(n), type="VEC3"),
                dict(bufferView=tv, componentType=5126, count=len(uv), type="VEC2"),
                dict(bufferView=iv, componentType=5125, count=f.size, type="SCALAR"),
            ]
            k = len(accessors)
            meshes.append(dict(name=pc["key"], primitives=[dict(
                attributes=dict(POSITION=k - 4, NORMAL=k - 3, TEXCOORD_0=k - 2), indices=k - 1,
                material=material(pc["key"]))]))
            nodes.append(dict(name=pc["key"], mesh=len(meshes) - 1))
            kids.append(len(nodes) - 1)
        nodes.append(dict(name=name, children=kids))
        roots.append(len(nodes) - 1)
    nodes.append(dict(name="GalacticBlasters", children=roots))
    gltf = dict(asset=dict(version="2.0", generator="galactic-tycoon gen_meshes.py"), scene=0,
                scenes=[dict(nodes=[len(nodes) - 1])], nodes=nodes, meshes=meshes, materials=materials,
                accessors=accessors, bufferViews=views, buffers=[dict(byteLength=offset)])
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * ((-len(js)) % 4)
    binary = b"".join(bin_chunks)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(binary)))
        fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        fh.write(struct.pack("<II", len(binary), 0x004E4942) + binary)


def lua_v3(x):
    return "Vector3.new(%s)" % ", ".join("%g" % round(float(a), 4) for a in x)


def lua_entry(gid, design, pieces):
    centers = {}
    for pc in pieces:
        lo, hi = pc["v"].min(axis=0), pc["v"].max(axis=0)
        centers[pc["key"]] = (lo + hi) / 2
    lines = [f"\t{gid} = {{"]
    lines.append(f"\t\thandle = {lua_v3(centers['Handle'])},")
    lines.append(f"\t\tmuzzle = {lua_v3(design['muzzle'])},")
    lines.append("\t\tpieces = {")
    for pc in pieces:
        lo, hi = pc["v"].min(axis=0), pc["v"].max(axis=0)
        lines.append(f"\t\t\t{pc['key']} = {{ center = {lua_v3((lo + hi) / 2)}, size = {lua_v3(hi - lo)} }},")
    lines.append("\t\t},")
    lines.append("\t\tglow = {")
    for p in design["parts"]:
        if not p.get("n"):
            continue
        r = p.get("r") or [0, 0, 0]
        col = p.get("glow", (255, 255, 255))
        lines.append("\t\t\t{ shape = %q, size = %s, pos = %s, rot = %s, color = Color3.fromRGB(%d, %d, %d), transparency = %g },"
                     .replace("%q", '"%s"') % (p["s"], lua_v3(p["z"]), lua_v3(p["p"]), lua_v3(r), *col, p.get("t") or 0))
    lines.append("\t\t},")
    lines.append("\t},")
    return lines


def main():
    only = set(sys.argv[1:])
    os.makedirs(os.path.join(ROOT, "meshes"), exist_ok=True)
    os.makedirs("/tmp/meshprev", exist_ok=True)
    models, lua = [], []
    for gid, design in DESIGNS.items():
        if only and gid not in only:
            continue
        static, spin = spin_split(gid, design)
        pieces = build_pieces(static, STYLE, "Blaster")
        if spin:
            pieces += build_pieces(spin, dict(STYLE, tris=6000), "Blaster")
        models.append((f"Gear_{gid}", pieces))
        lua += lua_entry(gid, design, pieces)
        print(f"{gid}: {sum(len(p['f']) for p in pieces)} tris in {len(pieces)} pieces", flush=True)
    out = "meshes/GalacticBlasters.glb" if not only else "/tmp/meshprev/partial.glb"
    write_glb(os.path.join(ROOT, out) if not only else out, models)
    if not only:
        with open(os.path.join(ROOT, "src/shared/BlasterMeshes.luau"), "w") as fh:
            fh.write("--!strict\n-- Generated by tools/gen_meshes.py. Do not edit by hand.\n"
                     "-- Where the glowing parts and the muzzle go on each imported weapon mesh.\n"
                     "-- Positions are in design space (grip at 0,0,0, barrel along -Z).\n\n"
                     "local M = {}\n\nM.colors = {\n" +
                     "".join(f"\t{k} = Color3.fromRGB({r}, {g}, {b}),\n" for k, (r, g, b) in PALETTE.items()) +
                     "}\n\nM.gear = {\n" + "\n".join(lua) + "\n}\n\nreturn M\n")


if __name__ == "__main__":
    main()
