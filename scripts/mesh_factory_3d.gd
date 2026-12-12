class_name MeshFactory3D
extends RefCounted
## Organische Mesh-Generatoren (keine Lego-Primitiven mehr).
## Loft = glatte Muskel-/Koerperformen aus Querschnitten, Ellipsoid = geformter Kopf,
## Shell = gebogene Ruestungsplatten. Alles eigene Designs, Low-Poly, glatte Normalen.

## Glattes Rohr aus Profil-Punkten. Profil: Array von Vector3(y, radius_x, radius_z).
## Optional mit Endkappen. UV: u = Umfang, v = Laenge.
static func loft(profile: Array, radial_segments: int = 20, cap_start: bool = true, cap_end: bool = true, uv_v_scale: float = 1.0) -> ArrayMesh:
	if profile.size() > 1 and (profile[0] as Vector3).x > (profile[profile.size() - 1] as Vector3).x:
		profile = profile.duplicate()
		profile.reverse()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var rows: int = profile.size()
	for r in rows:
		var p: Vector3 = profile[r]
		var v: float = float(r) / float(maxi(rows - 1, 1)) * uv_v_scale
		for c in radial_segments + 1:
			var ang: float = float(c) / float(radial_segments) * TAU
			var x: float = sin(ang) * p.y
			var z: float = -cos(ang) * p.z
			verts.append(Vector3(x, p.x, z))
			uvs.append(Vector2(float(c) / float(radial_segments), v))
	for r in rows - 1:
		for c in radial_segments:
			var a: int = r * (radial_segments + 1) + c
			var b: int = a + 1
			var d: int = a + radial_segments + 1
			var e: int = d + 1
			indices.append_array([a, d, b, b, d, e])
	# Kappen (Faecher zum Mittelpunkt)
	if cap_start:
		var p0: Vector3 = profile[0]
		var center_idx: int = verts.size()
		verts.append(Vector3(0, p0.x, 0))
		uvs.append(Vector2(0.5, 0))
		for c in radial_segments:
			indices.append_array([center_idx, c, c + 1])
	if cap_end:
		var pe: Vector3 = profile[rows - 1]
		var center_idx2: int = verts.size()
		verts.append(Vector3(0, pe.x, 0))
		uvs.append(Vector2(0.5, uv_v_scale))
		var base: int = (rows - 1) * (radial_segments + 1)
		for c in radial_segments:
			indices.append_array([center_idx2, base + c + 1, base + c])
	return _build(verts, uvs, indices)

## Geformtes Ellipsoid (Kopf): Kiefer-Verjuengung, Wangenknochen, Stirn, Kinn.
## Blickrichtung -Z, UV wie SphereMesh (Gesicht bei u=0.5).
static func head_mesh(rx: float, ry: float, rz: float, radial_segments: int = 36, rings: int = 24) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for ring in rings + 1:
		var phi: float = float(ring) / float(rings) * PI  # 0 oben, PI unten
		var y_norm: float = cos(phi)  # 1 oben, -1 unten
		for c in radial_segments + 1:
			var theta: float = float(c) / float(radial_segments) * TAU
			# theta=0 -> -Z (Gesicht), u=0.5
			var dir := Vector3(sin(theta) * sin(phi), y_norm, -cos(theta) * sin(phi))
			var p := Vector3(dir.x * rx, dir.y * ry, dir.z * rz)
			# --- Formung ---
			var front: float = clampf(-dir.z, 0.0, 1.0)  # 1 = Gesichtsmite
			# Kiefer: unten schmaler
			if y_norm < -0.15:
				var t: float = clampf((-y_norm - 0.15) / 0.85, 0.0, 1.0)
				p.x *= 1.0 - t * 0.30
				p.z *= 1.0 - t * 0.12
			# Kinn: unten vorne leicht vor
			if y_norm < -0.72 and front > 0.55:
				p.z -= (front - 0.55) * 0.028 * clampf((-y_norm - 0.72) / 0.28, 0.0, 1.0)
			# Wangenknochen: seitlich vorne, mittlere Hoehe
			var cheek: float = exp(-pow((y_norm + 0.08) * 3.4, 2.0)) * clampf(absf(dir.x), 0.0, 1.0) * front
			p.x += signf(dir.x) * cheek * 0.006
			# Stirn: oben vorne leicht zurueck
			if y_norm > 0.45 and front > 0.4:
				p.z += (y_norm - 0.45) * front * 0.016
			# Nasenruecken: schmale Erhoehung in der Mitte
			var nose: float = exp(-pow(dir.x * 7.5, 2.0)) * exp(-pow((y_norm + 0.28) * 3.2, 2.0)) * front
			p.z -= nose * 0.020
			# Augenhoehlen: leicht einziehen
			var socket: float = exp(-pow((absf(dir.x) - 0.34) * 6.0, 2.0)) * exp(-pow((y_norm - 0.02) * 5.0, 2.0)) * front
			p.z += socket * 0.005
			verts.append(p)
			uvs.append(Vector2(0.5 + theta / TAU, float(ring) / float(rings)))
	for ring in rings:
		for c in radial_segments:
			var a: int = ring * (radial_segments + 1) + c
			var b: int = a + 1
			var d: int = a + radial_segments + 1
			var e: int = d + 1
			indices.append_array([a, d, b, b, d, e])
	return _build(verts, uvs, indices)

static func _wrap_u(theta: float) -> float:
	# u so, dass theta=0 (Gesicht, -Z) bei u=0.5 liegt und die Naht hinten ist
	return theta / TAU

## Gebogene Platte (Ruestung): Teil eines Lofts, nur ein Winkelbereich, mit Dicke-Illusion durch Rand.
## arc_center: Winkel-Mitte (0 = vorne -Z), arc_width: Breite in Radiant.
static func shell(profile: Array, arc_center: float, arc_width: float, segments: int = 14, uv_v_scale: float = 1.0) -> ArrayMesh:
	if profile.size() > 1 and (profile[0] as Vector3).x > (profile[profile.size() - 1] as Vector3).x:
		profile = profile.duplicate()
		profile.reverse()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var rows: int = profile.size()
	for r in rows:
		var p: Vector3 = profile[r]
		var v: float = float(r) / float(maxi(rows - 1, 1)) * uv_v_scale
		for c in segments + 1:
			var t: float = float(c) / float(segments)
			var ang: float = arc_center + (t - 0.5) * arc_width
			var x: float = sin(ang) * p.y
			var z: float = -cos(ang) * p.z
			verts.append(Vector3(x, p.x, z))
			uvs.append(Vector2(t, v))
	for r in rows - 1:
		for c in segments:
			var a: int = r * (segments + 1) + c
			var b: int = a + 1
			var d: int = a + segments + 1
			var e: int = d + 1
			indices.append_array([a, d, b, b, d, e])
	return _build(verts, uvs, indices)

## Klingen-Mesh: rautenfoermiger Querschnitt, verjuengt zur Spitze.
static func blade_mesh(length: float, width: float, thickness: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# Profil: [y, Breiten-Faktor]
	var profile: Array = [
		[0.0, 1.0], [length * 0.55, 0.96], [length * 0.82, 0.88],
		[length * 0.94, 0.62], [length, 0.02],
	]
	var rows: int = profile.size()
	# 4 Ecken pro Reihe: links, vorne, rechts, hinten (Raute)
	for r in rows:
		var y: float = profile[r][0]
		var f: float = profile[r][1]
		var w: float = width * 0.5 * f
		var t: float = thickness * 0.5 * f
		var corners: Array = [Vector3(-w, y, 0), Vector3(0, y, -t), Vector3(w, y, 0), Vector3(0, y, t)]
		for ci in 4:
			verts.append(corners[ci])
			uvs.append(Vector2(float(ci) / 4.0, y / length))
		verts.append(corners[0])
		uvs.append(Vector2(1.0, y / length))
	for r in rows - 1:
		for c in 4:
			var a: int = r * 5 + c
			var b: int = a + 1
			var d: int = a + 5
			var e: int = d + 1
			indices.append_array([a, d, b, b, d, e])
	return _build(verts, uvs, indices)

static func _build(verts: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, indices.size(), 3):
		var a: int = indices[i]
		var b: int = indices[i + 1]
		var c: int = indices[i + 2]
		var n: Vector3 = (verts[b] - verts[a]).cross(verts[c] - verts[a])
		normals[a] += n
		normals[b] += n
		normals[c] += n
	for i in normals.size():
		var n: Vector3 = normals[i]
		normals[i] = n.normalized() if n.length() > 0.0001 else Vector3.UP
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
