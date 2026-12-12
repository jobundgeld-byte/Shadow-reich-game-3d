# Bemalt das untexturierte Meshy-Modell in Schatten-Farben (Vertex-Farben, Zonen-Heuristik).
import trimesh, numpy as np

scene = trimesh.load("assets/models/krieger_meshy_raw.glb")
mesh = scene.to_geometry()
mesh.apply_translation([0, -mesh.bounds[0][1], 0])
# Front (+Z) nach -Z drehen (Godot-Konvention)
mesh.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [0, 1, 0]))
dec = mesh.simplify_quadric_decimation(face_count=18000)
print("faces:", len(dec.faces), "verts:", len(dec.vertices))

v = dec.vertices.copy()
H = v[:, 1].max()
h = v[:, 1] / H          # Hoehe 0..1
x = v[:, 0]
z = v[:, 2]              # vorne = -Z
n = dec.vertex_normals.copy()

def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def mix(c1, c2, w):
    return c1 * (1 - w[:, None]) + c2[None, :] * w[:, None]

# Farben (linear-ish, sRGB-Werte)
SKIN   = np.array([0.80, 0.58, 0.44])
HAIR   = np.array([0.05, 0.045, 0.06])
ARMOR  = np.array([0.145, 0.13, 0.185])   # schwarz-violett
STEEL  = np.array([0.40, 0.42, 0.47])
GOLD   = np.array([0.74, 0.52, 0.19])
LEATHER= np.array([0.32, 0.20, 0.12])
CLOTH  = np.array([0.17, 0.15, 0.24])   # dunkles Violett
CAPE   = np.array([0.235, 0.13, 0.44])   # Violett
BLADE  = np.array([0.78, 0.80, 0.86])

col = np.tile(ARMOR, (len(v), 1))

# Beine: Stoff, Schienbein vorne Stahl, Stiefel Leder
w = smooth(0.40, 0.36, h)
col = mix(col, CLOTH, w)
greave = smooth(0.30, 0.24, h) * smooth(-0.02, -0.10, z) * smooth(0.30, 0.22, np.abs(x))
col = mix(col, STEEL, greave * 0.9)
boots = smooth(0.13, 0.09, h)
col = mix(col, LEATHER, boots)
# Rock/Tassets Stahl dunkel
skirt = smooth(0.52, 0.48, h) * smooth(0.36, 0.42, h)
col = mix(col, ARMOR * 1.25, skirt)
# Guertel Leder + Goldschnalle vorne Mitte
belt = smooth(0.565, 0.545, h) * smooth(0.495, 0.52, h) * smooth(0.34, 0.26, np.abs(x))
col = mix(col, LEATHER, belt)
buckle = belt * smooth(0.07, 0.03, np.abs(x)) * smooth(-0.06, -0.13, z)
col = mix(col, GOLD, buckle)
# Brustpanzer etwas heller + Gold-Mittelgrat
chest = smooth(0.56, 0.62, h) * smooth(0.82, 0.76, h) * smooth(0.30, 0.22, np.abs(x))
col = mix(col, ARMOR * 1.45, chest * 0.85)
ridge = chest * smooth(0.045, 0.015, np.abs(x)) * smooth(-0.05, -0.12, z)
col = mix(col, GOLD, ridge)
# Schulterplatten Stahl mit Goldrand oben
pauld = smooth(0.68, 0.74, h) * smooth(0.20, 0.30, np.abs(x)) * smooth(0.90, 0.84, h)
col = mix(col, STEEL * 0.85, pauld)
pauld_gold = pauld * smooth(0.80, 0.845, h)
col = mix(col, GOLD, pauld_gold * 0.8)
# Arme: Aermel/Ruestung, Haende Haut
arms = smooth(0.24, 0.32, np.abs(x)) * smooth(0.74, 0.68, h) * smooth(0.40, 0.46, h)
col = mix(col, ARMOR * 1.2, arms)
hands = smooth(0.24, 0.32, np.abs(x)) * smooth(0.50, 0.455, h) * smooth(0.36, 0.42, h)
col = mix(col, SKIN, hands)
# Umhang hinten violett, Saum Gold
cape = smooth(0.10, 0.20, z) * smooth(0.84, 0.78, h)
col = mix(col, CAPE, cape)
cape_hem = cape * smooth(0.10, 0.05, h)
col = mix(col, GOLD, cape_hem * 0.85)
# Schild (links, x negativ nach Drehung: pruefen) Stahl + violette Mitte + Goldrand
shield = smooth(-0.30, -0.40, x) * smooth(0.72, 0.66, h) * smooth(0.32, 0.40, h)
col = mix(col, STEEL, shield)
shield_mid = shield * smooth(0.55, 0.60, h) * smooth(0.64, 0.60, h) * smooth(-0.38, -0.46, x)
col = mix(col, CAPE, shield_mid * 0.9)
# Schwert (rechts, x positiv): Klinge hell, Griff Leder/Gold
sword = smooth(0.34, 0.44, x) * smooth(0.62, 0.56, h)
col = mix(col, BLADE, sword)
grip = smooth(0.34, 0.44, x) * smooth(0.50, 0.55, h) * smooth(0.66, 0.60, h)
col = mix(col, LEATHER, grip)
# Kopf: Haut, Haare oben/hinten
head = smooth(0.835, 0.865, h) * smooth(0.20, 0.13, np.abs(x))
col = mix(col, SKIN, head)
hair = head * np.maximum(smooth(0.905, 0.94, h), smooth(-0.03, 0.04, z) * smooth(0.865, 0.90, h))
col = mix(col, HAIR, hair)
beard = head * smooth(0.878, 0.858, h) * smooth(0.835, 0.85, h) * smooth(0.0, -0.05, z)
col = mix(col, np.array([0.16, 0.12, 0.10]), beard * 0.75)
eyes = head * smooth(0.895, 0.905, h) * smooth(0.925, 0.912, h) * smooth(-0.04, -0.08, z) * smooth(0.015, 0.035, np.abs(x)) * smooth(0.085, 0.065, np.abs(x))
col = mix(col, np.array([0.10, 0.08, 0.08]), eyes * 0.8)
# Hals Haut
neck = smooth(0.815, 0.845, h) * smooth(0.075, 0.05, np.abs(x))
col = mix(col, SKIN, neck * 0.9)

# Leichte Variation + AO: nach unten zeigende Flaechen dunkler
rng = np.random.default_rng(7)
noise = 0.94 + rng.random(len(v)) * 0.12
ao = 0.82 + 0.18 * np.clip(n[:, 1] * 0.5 + 0.5, 0, 1)
col = np.clip(col * noise[:, None] * ao[:, None], 0, 1)

rgba = np.hstack([col, np.ones((len(v), 1))])
dec.visual = trimesh.visual.ColorVisuals(mesh=dec, vertex_colors=(rgba * 255).astype(np.uint8))
dec.export("assets/models/krieger_painted_v2.glb")
print("exported krieger_painted_v2.glb")
