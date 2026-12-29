"""Der jetzige Stand zum Vergleich."""
import effekte_kampf as kampf
import effekte_welt as welt
from bausteine import *
from stoffe import *

treffer, treffer_schwach, tot, anfuehrer_ruf = kampf.treffer, kampf.treffer_schwach, kampf.brocken_tot, kampf.anfuehrer_ruf


def laeufer_laut(r, v):
    return np.zeros(proben(0.3)) + 1e-9 * rauschen(proben(0.3), r)  # gab es nicht


def laeufer_schritt(r, v):
    return 1e-9 * rauschen(proben(0.2), r)


panzer_laut = werfer_aus = laeufer_laut


def glocke(r, v):
    return welt.glocke(zufall(4), 0)


def bau_ruck(r, v):
    return 1e-9 * rauschen(proben(0.2), r)


bau_schluss = bau_ruck


def bau_schlag(r, v, gewicht):
    return bau_ruck(r, v)


def bau_musik(r, marken):
    return welt.hochbau(zufall([411, 0, 0]), 0)
