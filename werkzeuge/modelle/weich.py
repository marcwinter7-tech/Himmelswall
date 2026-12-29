"""Weiche, zusammengewachsene Formen für Hände, Körper und Kleidung: viele Kapseln und Kugeln verschmelzen zu einer Haut.
Gerechnet wird mit Abständen auf einem Raster, daraus entsteht eine glatte Fläche."""
from bau import * # bringt bpy mit, erst danach gibt es mathutils

class Weich:
    def __init__(s, k=.01): s.k = k; s.t = []

    # --- Bausteine. farbe und biege gelten für die Haut rund um das Teil; weg=True schneidet aus ---
    def kapsel(s, a, b, r1, r2=None, farbe='#ffffff', k=None, weg=False, biege=(0., 0.), platt=(1, 1, 1)):
        """Von a nach b, Dicke r1 nach r2. platt staucht quer (Faktor je Achse), biege läuft von a nach b"""
        a, b, p = np.array(a, float), np.array(b, float), np.array(platt, float); r2 = r1 if r2 is None else r2; d = b - a; l = max(d @ d, 1e-9)
        def f(P):
            t = np.clip((P - a) @ d / l, 0, 1); return np.linalg.norm((P - a - t[:, None] * d) / p, axis=1) - (r1 + (r2 - r1) * t)
        m = max(r1, r2) * p.max(); s.t.append((f, farbe, s.k if k is None else k, weg, np.minimum(a, b) - m, np.maximum(a, b) + m, lambda P: biege[0] + (biege[1] - biege[0]) * np.clip((P - a) @ d / l, 0, 1))); return s

    def kette(s, pkt, rad, **k):
        for i in range(len(pkt) - 1): s.kapsel(pkt[i], pkt[i + 1], rad[i] if isinstance(rad, (list, tuple)) else rad, rad[i + 1] if isinstance(rad, (list, tuple)) else rad, **k)
        return s

    def kugel(s, o, gr, m=None, farbe='#ffffff', k=None, weg=False, biege=0.):
        o = np.array(o, float); g = np.array(gr if isinstance(gr, (list, tuple)) else (gr,) * 3, float); R = np.array((m or Matrix()).to_3x3(), float)
        def f(P):
            q = (P - o) @ R; k0 = np.linalg.norm(q / g, axis=1); k1 = np.linalg.norm(q / g ** 2, axis=1); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        s.t.append((f, farbe, s.k if k is None else k, weg, o - g.max(), o + g.max(), lambda P: np.full(len(P), biege))); return s

    def kasten(s, o, gr, m=None, rund=.01, farbe='#ffffff', k=None, weg=False, biege=0.):
        """gr = volle Kantenlängen"""
        o = np.array(o, float); g = np.array(gr, float) / 2 - rund; R = np.array((m or Matrix()).to_3x3(), float); w = np.linalg.norm(g) + rund
        def f(P):
            q = np.abs((P - o) @ R) - g; return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - rund
        s.t.append((f, farbe, s.k if k is None else k, weg, o - w, o + w, lambda P: np.full(len(P), biege))); return s

    def abstand(s, P):
        D = np.full(len(P), 9.)
        for f, _, k, weg, *_r in s.t:
            e = f(P)
            if weg: e = -e; h = np.clip(.5 - .5 * (D - e) / max(k, 1e-6), 0, 1); D = D * (1 - h) + e * h + k * h * (1 - h)
            else: h = np.clip(.5 + .5 * (D - e) / max(k, 1e-6), 0, 1); D = D * (1 - h) + e * h - k * h * (1 - h)
        return D

    # --- Haut bilden und ins Modell legen ---
    def in_modell(s, mo, fein, m=Matrix(), teil=0, tint=0., glut=0., scharf=.004, verlauf=0., male=None, welle=None, biege=None):
        """fein = Rasterweite. male(P, N, C) -> C malt nach, welle(P) verschiebt die Haut (Falten), biege(P) ersetzt die Biegung der Teile"""
        da = [t for t in s.t if not t[3]]; lo = np.min([t[4] for t in da], 0) - fein * 2.5; hi = np.max([t[5] for t in da], 0) + fein * 2.5
        n = np.ceil((hi - lo) / fein).astype(int) + 1; ax = [lo[i] + np.arange(n[i]) * fein for i in range(3)]
        feld = (lambda Q: s.abstand(Q) + welle(Q)) if welle else s.abstand
        F = feld(np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3)).reshape(n)
        V, Q = _haut(F, lo, fein)
        def grad(P):
            e = fein * .3; G = np.stack([feld(P + np.eye(3)[i] * e) - feld(P - np.eye(3)[i] * e) for i in range(3)], 1) / (2 * e); return G
        for _ in range(3):
            G = grad(V); V = V - np.clip(feld(V), -fein, fein)[:, None] * G / np.maximum((G * G).sum(1), .2)[:, None]
        N = grad(V); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        # Farbe und Biegung kommen von den nächstgelegenen Teilen
        D = np.stack([t[0](V) for t in da], 1); W = np.exp(-(D - D.min(1, keepdims=True)) / scharf); W /= W.sum(1, keepdims=True)
        C = W @ np.stack([hexf(t[1]) for t in da]); B = biege(V) if biege else (W * np.stack([t[6](V) for t in da], 1)).sum(1)
        if verlauf: C = C * (1 + verlauf * ((V[:, 1:2] - V[:, 1].min()) / max(np.ptp(V[:, 1]), 1e-6) - .5) * 2)
        if male: C = male(V, N, C)
        M = np.array(m); V2 = V @ M[:3, :3].T + M[:3, 3]; o = len(mo.v)
        mo.v += [tuple(v) for v in V2]; mo.c += list(np.clip(C, 0, 1)); mo.uv += [(glut, tint)] * len(V); mo.uv2 += [(teil, float(np.clip(b, 0, 1))) for b in B]
        if np.linalg.det(M[:3, :3]) < 0: Q = Q[:, ::-1]
        mo.f += (Q + o).tolist(); return mo

def _haut(F, lo, h):
    """Surface Nets: ein Punkt je Rasterzelle, durch die die Oberfläche läuft, dazwischen Vierecke"""
    I = F < 0; n = np.array(F.shape); c = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    S = sum(I[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k].astype(int) for i, j, k in c); da = (S > 0) & (S < 8)
    Z = np.argwhere(da); nr = np.full(da.shape, -1); nr[da] = np.arange(len(Z)); P = np.zeros((len(Z), 3)); w = np.zeros(len(Z))
    for a in c:
        for ax in range(3):
            if a[ax]: continue
            b = list(a); b[ax] = 1; fa = F[tuple((Z + a).T)]; fb = F[tuple((Z + b).T)]; x = (fa < 0) != (fb < 0)
            t = np.where(x, fa / np.where(x, fa - fb, 1), 0); p = np.array(a, float) + t[:, None] * np.eye(3)[ax]; P[x] += p[x]; w[x] += 1
    V = lo + (Z + P / w[:, None]) * h; Q = []
    for ax in range(3):
        u, v = [(1, 2), (2, 0), (0, 1)][ax]; sl = [slice(None)] * 3; sr = [slice(None)] * 3; sl[ax] = slice(0, -1); sr[ax] = slice(1, None)
        K = np.argwhere(I[tuple(sl)] != I[tuple(sr)]); K = K[(K[:, u] > 0) & (K[:, v] > 0)]; eu, ev = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[v]
        q = np.stack([nr[tuple((K + d).T)] for d in (-eu - ev, -ev, 0 * eu, -eu)], 1); innen = I[tuple(K.T)]; q[~innen] = q[~innen][:, ::-1]; Q.append(q)
    return V, np.concatenate(Q)
