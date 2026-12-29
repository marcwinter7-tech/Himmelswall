"""Baukasten für die Modelle: einfache Formen, Farben an den Ecken, weiche Schatten in den Ecken, Export als GLB.
Achsen beim Bauen wie in Godot: x rechts, y hoch, z nach vorn. Jeder Punkt trägt:
Farbe, UV = (Glühen, Einfärbbar), UV2 = (Körperteil für die Bewegung im Shader, Biegung 0..1)."""
import bpy, bmesh, math, random
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

def hexf(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return np.array([x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c])

def dreh(x=0, y=0, z=0):
    return Matrix.Rotation(math.radians(y), 4, 'Y') @ Matrix.Rotation(math.radians(x), 4, 'X') @ Matrix.Rotation(math.radians(z), 4, 'Z')

def ort(x=0, y=0, z=0): return Matrix.Translation((x, y, z))

class Modell:
    def __init__(s, name, saat=1):
        s.name = name; s.v = []; s.f = []; s.c = []; s.uv = []; s.uv2 = []; s.r = random.Random(saat); s.n = 0

    # --- Grundstück: nimmt ein bmesh, stellt es auf und färbt es ---
    def dazu(s, bm, farbe, m=Matrix(), glut=0., tint=0., teil=0, streu=.05, verlauf=0., biege=None, farbe2=None, misch=None):
        bm.transform(m); bm.verts.ensure_lookup_table()
        basis = hexf(farbe) if isinstance(farbe, str) else np.array(farbe)
        basis = basis * (1 + s.r.uniform(-streu, streu) * 2)
        zwei = hexf(farbe2) if farbe2 else None
        ys = [v.co.y for v in bm.verts]; lo, hi = min(ys), max(ys)
        o = len(s.v)
        for v in bm.verts:
            c = basis.copy(); t = (v.co.y - lo) / max(hi - lo, 1e-4)
            if zwei is not None:
                k = misch(v.co, v.normal) if misch else t
                c = c * (1 - k) + zwei * k
            c = c * (1 + verlauf * (t - .5) * 2)
            s.v.append(tuple(v.co)); s.c.append(np.clip(c, 0, 1)); s.uv.append((glut, tint))
            s.uv2.append((teil, biege(v.co) if biege else 0.))
        s.f += [[x.index + o for x in f.verts] for f in bm.faces]
        bm.free(); return s

    # --- Formen ---
    def kiste(s, gr, farbe, m=Matrix(), fase=.06, seg=2, wackel=0., unten=1., **k):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            u = unten if v.co.y < 0 else 1.
            v.co = Vector((v.co.x * gr[0] * u, v.co.y * gr[1], v.co.z * gr[2] * u)) + Vector([s.r.uniform(-1, 1) * wackel for _ in range(3)])
        if fase: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(fase, min(gr) * .45), segments=seg, profile=.6, affect='EDGES', clamp_overlap=True)
        bm.normal_update(); return s.dazu(bm, farbe, m, **k)

    def rund(s, r1, r2, h, farbe, m=Matrix(), ecken=12, fase=.04, seg=2, wackel=0., **k):
        """Zylinder oder Kegelstumpf, r1 unten, r2 oben, steht auf y=0"""
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=ecken, radius1=r1, radius2=max(r2, .001), depth=h)
        bm.transform(ort(0, h / 2, 0) @ Matrix.Rotation(-math.pi / 2, 4, 'X'))
        if wackel:
            for v in bm.verts: v.co += Vector([s.r.uniform(-1, 1) * wackel for _ in range(3)])
        if fase:
            ed = [e for e in bm.edges if len(e.link_faces) == 2 and max(len(f.verts) for f in e.link_faces) > 4]
            bmesh.ops.bevel(bm, geom=ed, offset=min(fase, h * .4, max(r1, r2) * .4), segments=seg, profile=.6, affect='EDGES', clamp_overlap=True)
        bm.normal_update(); return s.dazu(bm, farbe, m, **k)

    def fels(s, gr, farbe, m=Matrix(), punkte=14, fase=.12, saat=None, seg=2, **k):
        """Behauener Brocken: Hülle um zufällige Punkte, Kanten gebrochen"""
        r = random.Random(saat if saat is not None else s.r.random()); bm = bmesh.new()
        for i in range(punkte):
            t = math.acos(1 - 2 * (i + .5) / punkte); p = math.pi * (1 + 5 ** .5) * i + r.uniform(-.35, .35)
            q = r.uniform(.86, 1.08)
            bm.verts.new((math.sin(t) * math.cos(p) * gr[0] * q, math.cos(t) * gr[1] * q, math.sin(t) * math.sin(p) * gr[2] * q))
        e = bmesh.ops.convex_hull(bm, input=bm.verts[:]); 
        bmesh.ops.delete(bm, geom=[g for g in e['geom_interior'] if isinstance(g, bmesh.types.BMVert)], context='VERTS')
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(12), verts=bm.verts[:], edges=bm.edges[:])
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=fase * min(gr), segments=seg, profile=.6, affect='EDGES', clamp_overlap=True)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.normal_update()
        return s.dazu(bm, farbe, m, **k)

    def kugel(s, gr, farbe, m=Matrix(), fein=3, beule=0., welle=1.5, zapfen=0., **k):
        """Rundliche Form; beule verformt sie mit Rauschen, zapfen lässt den Rand unten zipfeln (Moos)"""
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=fein, radius=1)
        o = Vector([s.r.uniform(-50, 50) for _ in range(3)])
        for v in bm.verts:
            n = v.co.copy(); q = 1 + beule * noise.noise(n * welle + o)
            if zapfen and n.y < .15:
                a = math.atan2(n.z, n.x); q *= 1 + zapfen * max(0, math.sin(a * 7 + noise.noise(n * 2 + o) * 4)) * .6
            v.co = Vector((n.x * gr[0] * q, n.y * gr[1] * q, n.z * gr[2] * q))
            if zapfen and n.y < .15: v.co.y -= zapfen * gr[1] * max(0, math.sin(math.atan2(n.z, n.x) * 7 + noise.noise(n * 2 + o) * 4))
        bm.normal_update(); return s.dazu(bm, farbe, m, **k)

    def kristall(s, h, r, m=Matrix(), farbe='#e23400', glut=1., teil=7, ecken=6, **k):
        bm = bmesh.new(); ringe = []
        for y, q in ((-h * .15, .75), (h * .62, 1.)):
            ringe.append([bm.verts.new((math.cos(a) * r * q, y, math.sin(a) * r * q)) for a in [i * math.tau / ecken + .3 for i in range(ecken)]])
        sp = bm.verts.new((r * .15, h, 0)); bo = bm.verts.new((0, -h * .3, 0))
        for i in range(ecken):
            j = (i + 1) % ecken
            bm.faces.new((ringe[0][j], ringe[0][i], ringe[1][i], ringe[1][j])); bm.faces.new((ringe[1][j], ringe[1][i], sp)); bm.faces.new((ringe[0][i], ringe[0][j], bo))
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=r * .08, segments=1, affect='EDGES', clamp_overlap=True)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update()
        return s.dazu(bm, farbe, m, glut=glut, teil=teil, farbe2='#ff7208', **k)

    def rohr(s, pkt, rad, farbe, ecken=8, m=Matrix(), **k):
        """Schlauch durch Punkte, rad ist Zahl oder Liste"""
        P = [Vector(p) for p in pkt]; R = rad if isinstance(rad, (list, tuple)) else [rad] * len(P); bm = bmesh.new(); ringe = []; alt = None
        for i, p in enumerate(P):
            t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            a = (alt - t * alt.dot(t)).normalized() if alt else t.orthogonal().normalized(); alt = a; b = t.cross(a)
            ringe.append([bm.verts.new(p + (a * math.cos(w) + b * math.sin(w)) * R[i]) for w in [j * math.tau / ecken for j in range(ecken)]])
        for x, y in zip(ringe, ringe[1:]):
            for i in range(ecken): bm.faces.new((x[i], x[(i + 1) % ecken], y[(i + 1) % ecken], y[i]))
        bm.faces.new(ringe[0][::-1]); bm.faces.new(ringe[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); return s.dazu(bm, farbe, m, **k)

    def platte(s, umriss, dicke, farbe, m=Matrix(), fase=.03, **k):
        """Umriss in x/y, nach z ausgezogen"""
        bm = bmesh.new(); vs = [bm.verts.new((x, y, -dicke / 2)) for x, y in umriss]; f = bm.faces.new(vs)
        e = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, verts=[g for g in e['geom'] if isinstance(g, bmesh.types.BMVert)], vec=(0, 0, dicke))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        if fase: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=fase, segments=2, profile=.6, affect='EDGES', clamp_overlap=True)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.normal_update()
        return s.dazu(bm, farbe, m, **k)

    def drehteil(s, profil, farbe, m=Matrix(), ecken=16, **k):
        """Profil (Radius, Höhe) um y gedreht"""
        bm = bmesh.new(); ringe = [[bm.verts.new((math.cos(a) * max(r, .001), y, math.sin(a) * max(r, .001))) for a in [i * math.tau / ecken for i in range(ecken)]] for r, y in profil]
        for a, b in zip(ringe, ringe[1:]):
            for i in range(ecken): bm.faces.new((a[i], b[i], b[(i + 1) % ecken], a[(i + 1) % ecken]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.0005); bm.normal_update()
        return s.dazu(bm, farbe, m, **k)

    def halm(s, h, b, farbe, m=Matrix(), biegung=.3, farbe2=None, **k):
        """Flaches Blatt, unten breit, oben spitz"""
        bm = bmesh.new(); L = []
        for i in range(4):
            t = i / 3; q = b * (1 - t * .92); L.append([bm.verts.new((-q / 2, h * t, biegung * h * t * t)), bm.verts.new((q / 2, h * t, biegung * h * t * t))])
        for x, y in zip(L, L[1:]): bm.faces.new((x[0], x[1], y[1], y[0]))
        # Rückseite als eigenes Blatt, weil der Shader Rückseiten weglässt
        e = bmesh.ops.duplicate(bm, geom=bm.faces[:]); bmesh.ops.reverse_faces(bm, faces=[g for g in e['geom'] if isinstance(g, bmesh.types.BMFace)])
        bm.normal_update(); return s.dazu(bm, farbe, m, farbe2=farbe2, biege=lambda c: 1., **k)

    # --- fertigstellen ---
    def netz(s, ao=48, weite=2.5, staerke=.75, boden=None):
        V = np.array(s.v, dtype=float); C = np.array(s.c)
        me = bpy.data.meshes.new(s.name); me.from_pydata([(x, -z, y) for x, y, z in s.v], [], s.f); me.validate(); me.update()
        flaeche = np.zeros((len(V), 3))
        for p in me.polygons:
            n = np.array(p.normal) * p.area
            for i in p.vertices: flaeche[i] += n
        N = flaeche / np.maximum(np.linalg.norm(flaeche, axis=1, keepdims=True), 1e-9)
        if ao:
            tris = [tuple(p.vertices) for p in me.polygons]; W = [v.co.copy() for v in me.vertices]
            if boden is not None:
                g = 60; o = len(W); W += [Vector((-g, -g, boden)), Vector((g, -g, boden)), Vector((g, g, boden)), Vector((-g, g, boden))]; tris.append((o, o + 1, o + 2, o + 3))
            baum = BVHTree.FromPolygons(W, tris); rr = random.Random(7); D = []
            for i in range(ao):
                z = 1 - (i + .5) / ao; a = i * 2.39996; q = math.sqrt(1 - z * z); D.append(Vector((q * math.cos(a), q * math.sin(a), z)))
            for i in range(len(V)):
                n = Vector(N[i]); 
                if n.length < .5: continue
                q = Vector((0, 0, 1)).rotation_difference(n); p = W[i] + n * weite * .012; zu = 0.; ges = 0.
                for d in D:
                    w = d.z; ges += w; t = baum.ray_cast(p, q @ d, weite)
                    if t[0] is not None: zu += w * (1 - t[3] / weite * .7)
                a = 1 - staerke * zu / ges
                if s.uv[i][0] < .5: C[i] *= np.array([a ** 1.15, a ** 1.08, a ** .92]) # Ecken werden dunkler und etwas kühler
        # Der Shader rechnet hoch 2,2 zurück: Godot speichert nur 8 Bit, so bleiben dunkle Töne glatt
        fa = me.color_attributes.new('Farbe', 'FLOAT_COLOR', 'POINT'); fa.data.foreach_set('color', np.c_[np.clip(C, 0, 1) ** (1 / 2.2), np.ones(len(C))].ravel().astype('f'))
        li = np.empty(len(me.loops), 'i'); me.loops.foreach_get('vertex_index', li)
        for nm, w in (('UV', s.uv), ('UV2', s.uv2)):
            l = me.uv_layers.new(name=nm); a = np.array(w, 'f')[li]; a[:, 1] = 1 - a[:, 1]  # GLTF dreht v um
            l.data.foreach_set('uv', a.ravel())
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        me.normals_split_custom_set([tuple(N[i]) for i in li])
        me.color_attributes.active_color = me.color_attributes['Farbe']
        ob = bpy.data.objects.new(s.name, me); bpy.context.scene.collection.objects.link(ob)
        print('%-22s %6d Punkte %6d Flächen' % (s.name, len(V), len(s.f))); return ob

def leeren():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def speichern(pfad):
    bpy.ops.export_scene.gltf(filepath=pfad, export_format='GLB', export_materials='NONE', export_vertex_color='ACTIVE', export_all_vertex_colors=False,
        export_normals=True, export_texcoords=True, export_animations=False, export_yup=True, export_apply=False)
