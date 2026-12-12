# Detail-Textur fuer den KI-Krieger: UV-Unwrap (xatlas) + pro-Pixel-Bemalung im 3D-Raum.
# Gesicht, Ruestungs-Details, Emblem, Materialkarten (Metall/Rauheit). Eigene Designs.
import trimesh, numpy as np, xatlas
from PIL import Image

TEX = 1024
scene = trimesh.load("assets/models/krieger_meshy_raw.glb")
mesh = scene.to_geometry()
mesh.apply_translation([0, -mesh.bounds[0][1], 0])
mesh.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [0, 1, 0]))
dec = mesh.simplify_quadric_decimation(face_count=22000)
print("faces:", len(dec.faces), "verts:", len(dec.vertices))

# UV-Unwrap
atlas = xatlas.Atlas()
atlas.add_mesh(dec.vertices.astype(np.float32), dec.faces.astype(np.uint32))
chart_options = xatlas.ChartOptions()
pack_options = xatlas.PackOptions()
pack_options.resolution = TEX
pack_options.padding = 2
atlas.generate(chart_options=chart_options, pack_options=pack_options)
vmapping, indices, uvs = atlas[0]
verts = dec.vertices[vmapping]
faces = indices.reshape(-1, 3)
print("unwrap verts:", len(verts), "faces:", len(faces))

# Normalen fuer neue Vertices (aus Original uebernehmen)
normals = dec.vertex_normals[vmapping]

H = verts[:, 1].max()

def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def paint(P, N):
    """P: (M,3) Positionen, N: (M,3) Normalen -> albedo (M,3), metal (M), rough (M)"""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    h = y / H
    ax = np.abs(x)
    SKIN = np.array([0.86, 0.64, 0.50]); HAIR = np.array([0.055, 0.05, 0.065])
    ARMOR = np.array([0.27, 0.24, 0.34]); STEEL = np.array([0.56, 0.58, 0.63])
    GOLD = np.array([0.78, 0.55, 0.20]); LEATHER = np.array([0.34, 0.21, 0.13])
    CLOTH = np.array([0.24, 0.21, 0.33]); CAPE = np.array([0.31, 0.18, 0.53])
    BLADE = np.array([0.80, 0.82, 0.88])
    col = np.tile(ARMOR, (len(P), 1))
    metal = np.full(len(P), 0.25); rough = np.full(len(P), 0.45)
    def mix(c, w, m=None, r=None):
        nonlocal col, metal, rough
        col = col * (1 - w[:, None]) + c[None, :] * w[:, None]
        if m is not None: metal = metal * (1 - w) + m * w
        if r is not None: rough = rough * (1 - w) + r * w
    # Beine Stoff + Schienbein Stahl + Stiefel
    mix(CLOTH, smooth(0.40, 0.36, h), 0.0, 0.9)
    mix(STEEL, smooth(0.30, 0.24, h) * smooth(-0.02, -0.10, z) * smooth(0.30, 0.22, ax) * 0.92, 0.5, 0.35)
    mix(LEATHER, smooth(0.13, 0.09, h), 0.0, 0.75)
    # Rock + Guertel + Schnalle
    mix(ARMOR * 1.3, smooth(0.52, 0.48, h) * smooth(0.36, 0.42, h), 0.4, 0.42)
    belt = smooth(0.565, 0.545, h) * smooth(0.495, 0.52, h) * smooth(0.34, 0.26, ax)
    mix(LEATHER, belt, 0.0, 0.75)
    mix(GOLD, belt * smooth(0.07, 0.03, ax) * smooth(-0.06, -0.13, z), 0.65, 0.3)
    # Brust + Mittelgrat + Halbmond-Emblem vorne
    chest = smooth(0.56, 0.62, h) * smooth(0.82, 0.76, h) * smooth(0.30, 0.22, ax)
    mix(ARMOR * 1.5, chest * 0.85, 0.4, 0.4)
    mix(GOLD, chest * smooth(0.045, 0.015, ax) * smooth(-0.05, -0.12, z), 0.65, 0.3)
    # Schulterplatten Stahl + Goldrand
    pauld = smooth(0.68, 0.74, h) * smooth(0.20, 0.30, ax) * smooth(0.90, 0.84, h)
    mix(STEEL * 0.88, pauld, 0.5, 0.35)
    mix(GOLD, pauld * smooth(0.80, 0.845, h) * 0.85, 0.65, 0.3)
    # Arme + Haende
    mix(ARMOR * 1.25, smooth(0.24, 0.32, ax) * smooth(0.74, 0.68, h) * smooth(0.40, 0.46, h), 0.4, 0.42)
    mix(SKIN, smooth(0.24, 0.32, ax) * smooth(0.50, 0.455, h) * smooth(0.36, 0.42, h), 0.0, 0.6)
    # Umhang + Saum + grosses Halbmond-Emblem hinten
    cape = smooth(0.10, 0.20, z) * smooth(0.84, 0.78, h)
    mix(CAPE, cape, 0.0, 0.9)
    mix(GOLD, cape * smooth(0.10, 0.05, h) * 0.85, 0.6, 0.45)
    # Halbmond: Kreis minus versetzter Kreis, Mitte (0, h=0.58) hinten
    d1 = np.sqrt(x**2 + ((h - 0.58) * H)**2)
    d2 = np.sqrt((x - 0.055)**2 + ((h - 0.60) * H)**2)
    crescent = cape * smooth(0.16, 0.145, d1) * smooth(0.125, 0.14, d2)
    mix(np.array([0.88, 0.86, 0.92]), crescent * 0.95, 0.3, 0.5)
    star_d = np.sqrt((x - 0.09)**2 + ((h - 0.66) * H)**2)
    mix(GOLD, cape * smooth(0.035, 0.02, star_d), 0.8, 0.35)
    # Schild Stahl + Violett-Mitte + Goldrand (Ring ueber Hoehe/Abstand)
    shield = smooth(-0.30, -0.40, x) * smooth(0.72, 0.66, h) * smooth(0.32, 0.40, h)
    mix(STEEL, shield, 0.5, 0.35)
    mix(CAPE, shield * smooth(0.55, 0.60, h) * smooth(0.64, 0.60, h) * smooth(-0.38, -0.46, x) * 0.9, 0.4, 0.5)
    mix(GOLD, shield * (smooth(0.70, 0.685, h) * smooth(0.655, 0.67, h) + smooth(0.375, 0.39, h) * smooth(0.42, 0.405, h)) * 0.8, 1.0, 0.3)
    # Schwert Klinge + Griff
    mix(BLADE, smooth(0.34, 0.44, x) * smooth(0.62, 0.56, h), 0.65, 0.22)
    mix(LEATHER, smooth(0.34, 0.44, x) * smooth(0.50, 0.55, h) * smooth(0.66, 0.60, h), 0.0, 0.75)
    mix(GOLD, smooth(0.34, 0.44, x) * smooth(0.555, 0.575, h) * smooth(0.605, 0.59, h), 0.65, 0.3)
    # Kopf Haut + Haare + Gesicht
    head = smooth(0.835, 0.865, h) * smooth(0.20, 0.13, ax)
    mix(SKIN, head, 0.0, 0.58)
    hair = head * np.maximum(smooth(0.905, 0.94, h), smooth(-0.03, 0.04, z) * smooth(0.865, 0.90, h))
    # Haarstraehnen
    strands = 0.85 + 0.3 * (0.5 + 0.5 * np.sin(x * 260.0 + h * 40.0))
    mix(HAIR * strands[:, None].mean() if False else HAIR, hair, 0.0, 0.5)
    col = col * (1 - hair[:, None] * 0.0)  # Platzhalter
    hair_zone = hair > 0.5
    col[hair_zone] *= strands[hair_zone][:, None]
    front = smooth(0.0, -0.05, z)
    # Bart/Stoppeln
    mix(np.array([0.14, 0.11, 0.09]), head * smooth(0.882, 0.858, h) * smooth(0.835, 0.85, h) * front * 0.8, 0.0, 0.7)
    # Augen: weiss + Iris + Pupille (zwei Ellipsen)
    for sx in (-1, 1):
        ex = (x - sx * 0.040) / 0.034
        ey = (h - 0.902) * H / 0.022
        ed = ex**2 + ey**2
        mix(np.array([0.92, 0.90, 0.88]), head * front * smooth(1.0, 0.55, ed), 0.0, 0.35)
        mix(np.array([0.30, 0.18, 0.55]), head * front * smooth(0.30, 0.12, ed), 0.0, 0.3)
        mix(np.array([0.03, 0.03, 0.04]), head * front * smooth(0.08, 0.02, ed), 0.0, 0.3)
        # Brauen
        bx = (x - sx * 0.042) / 0.038
        by = (h - 0.924) * H / 0.014
        mix(HAIR, head * front * smooth(1.0, 0.4, bx**2 + by**2) * 0.95, 0.0, 0.6)
    # Nase Schatten + Mund
    mix(SKIN * 0.82, head * front * smooth(0.02, 0.008, ax) * smooth(0.885, 0.875, h) * smooth(0.855, 0.865, h), 0.0, 0.6)
    mx = x / 0.040; my = (h - 0.860) * H / 0.010
    mix(np.array([0.45, 0.24, 0.22]), head * front * smooth(1.0, 0.45, mx**2 + my**2) * 0.9, 0.0, 0.55)
    # Hals
    mix(SKIN, smooth(0.815, 0.845, h) * smooth(0.075, 0.05, ax) * 0.9, 0.0, 0.58)
    # Details: Kratzer/Abnutzung auf Metall, Stoff-Webung, Leder-Korn
    rng = np.random.default_rng(11)
    grain = rng.random(len(P))
    scratch = smooth(0.92, 1.0, np.sin((x * 1.7 + y * 2.3 + z) * 90.0 + grain * 6.0))
    col *= (1 - metal[:, None] * scratch[:, None] * 0.18)
    weave = 0.96 + 0.07 * np.sin(x * 700.0) * np.sin(y * 700.0)
    col *= (1 - (1 - metal)[:, None] * (1 - weave)[:, None] * smooth(0.85, 0.95, rough)[:, None])
    # Nieten auf Schulterplatten + Brust (Punktraster)
    rivet = smooth(0.012, 0.006, np.sqrt((np.mod(x + 0.05, 0.1) - 0.05)**2 + (np.mod(y + 0.05, 0.1) - 0.05)**2))
    mix(GOLD, rivet * (pauld + chest * 0.7) * smooth(0.05, 0.12, np.abs(N[:, 2])) * 0.9, 0.65, 0.3)
    # AO: unten dunkler + Hoehenverlauf
    ao = 0.88 + 0.12 * np.clip(N[:, 1] * 0.5 + 0.5, 0, 1)
    col *= ao[:, None]
    return np.clip(col, 0, 1), np.clip(metal, 0, 1), np.clip(rough, 0, 1)

# Rasterisieren: pro Pixel 3D-Position interpolieren, dann bemalen
albedo = np.zeros((TEX, TEX, 3), dtype=np.float64)
mr = np.zeros((TEX, TEX, 3), dtype=np.float64)  # G=Rauheit, B=Metall (glTF)
filled = np.zeros((TEX, TEX), dtype=bool)
uv_px = uvs * (TEX - 1)
for tri in faces:
    p = uv_px[tri]
    minx, miny = np.floor(p.min(axis=0)).astype(int)
    maxx, maxy = np.ceil(p.max(axis=0)).astype(int)
    minx, miny = max(minx, 0), max(miny, 0)
    maxx, maxy = min(maxx, TEX - 1), min(maxy, TEX - 1)
    if maxx < minx or maxy < miny:
        continue
    xs, ys = np.meshgrid(np.arange(minx, maxx + 1), np.arange(miny, maxy + 1))
    a, b, c = p[0], p[1], p[2]
    denom = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(denom) < 1e-9:
        continue
    w0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / denom
    w1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / denom
    w2 = 1 - w0 - w1
    inside = (w0 >= -0.01) & (w1 >= -0.01) & (w2 >= -0.01)
    if not inside.any():
        continue
    yy, xx = np.where(inside)
    W = np.stack([w0[inside], w1[inside], w2[inside]], axis=1)
    P = W @ verts[tri]
    N = W @ normals[tri]
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    col, metal, rough = paint(P, N)
    py = ys[inside]; px = xs[inside]
    albedo[py, px] = col
    mr[py, px, 1] = rough
    mr[py, px, 2] = metal
    filled[py, px] = True

print("filled texels:", filled.mean())
# Dilate: leere Texel aus Nachbarn fuellen (Naehte vermeiden)
for _ in range(24):
    if filled.all():
        break
    up = np.roll(filled, 1, 0); down = np.roll(filled, -1, 0)
    left = np.roll(filled, 1, 1); right = np.roll(filled, -1, 1)
    grow = (~filled) & (up | down | left | right)
    if not grow.any():
        break
    for img in (albedo, mr):
        acc = np.zeros_like(img); cnt = np.zeros(filled.shape)
        for sh, m in [((1, 0), up), ((-1, 0), down), ((0, 1), left), ((0, -1), right)]:
            acc += np.roll(img, sh, (0, 1)) * m[:, :, None]
            cnt += m
        img[grow] = acc[grow] / np.maximum(cnt[grow], 1)[:, None]
    filled |= grow
print("after dilate filled:", filled.mean())

# glTF: v-Achse (Textur oben = v 0) -> Bildzeile 0 oben, UV v=0 unten in xatlas? xatlas v nach oben.
# Bild umdrehen, damit Godot/glTF (v=0 oben im Bild) stimmt:
albedo_img = Image.fromarray((np.flipud(albedo) * 255).astype(np.uint8))
mr_img = Image.fromarray((np.flipud(mr) * 255).astype(np.uint8))
albedo_img.save("assets/models/krieger_albedo.png")
mr_img.save("assets/models/krieger_mr.png")

out = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
mat = trimesh.visual.material.PBRMaterial(
    name="SchattenKrieger",
    baseColorTexture=albedo_img,
    metallicRoughnessTexture=mr_img,
    metallicFactor=1.0, roughnessFactor=1.0,
)
out.visual = trimesh.visual.TextureVisuals(uv=uvs, material=mat)
out.export("assets/models/krieger_detail.glb")
print("exported krieger_detail.glb")
