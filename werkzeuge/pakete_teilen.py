#!/usr/bin/env python3
"""Teilt einen Export (ZIP) nach werkzeuge/pakete_aufteilung.json in Pakete. Wird von pakete_bauen.sh aufgerufen.

Aufruf: pakete_teilen.py PROJEKT EXPORT.zip ZIEL [VORIGES]
Schreibt ZIEL/NAME-PRUEFSUMME.pck und ZIEL/pakete.json. VORIGES ist der Ordner der letzten Freigabe (update/).
Godot baut dasselbe Modell nach jedem frischen Import ein wenig anders zusammen. Haben sich die Quelldateien
eines Pakets nicht geändert, wird deshalb das schon freigegebene Paket wieder verwendet: Niemand lädt es doppelt.
"""
import glob, hashlib, json, os, re, shutil, subprocess, sys, tempfile, zipfile

HIER = os.path.dirname(os.path.abspath(__file__))


def summe(pfad):
    h = hashlib.sha256()
    with open(pfad, "rb") as f:
        for stueck in iter(lambda: f.read(1 << 20), b""):
            h.update(stueck)
    return h.hexdigest()


def ende(text):
    print("FEHLER: " + text, file=sys.stderr)
    sys.exit(1)


def quellen_summe(projekt, auf, name, paket_von, godot):
    """Prüfsumme über alle Quelldateien, die zu diesem Paket gehören."""
    h = hashlib.sha256(godot.encode())
    liste = []
    for ordner, unter, dateien in os.walk(projekt):
        unter[:] = sorted(u for u in unter if not u.startswith(".") and not os.path.exists(os.path.join(ordner, u, ".gdignore")))
        for d in dateien:
            rel = os.path.relpath(os.path.join(ordner, d), projekt)
            if d.startswith(".") or rel in auf["nie_im_paket"] or rel in ("project.godot", "export_presets.cfg"):
                continue
            if any(re.search(v, rel) for v in auf["verboten"]) or paket_von(rel) != name:
                continue
            liste.append(rel)
    for rel in sorted(liste):
        h.update(("%s %s\n" % (rel, summe(os.path.join(projekt, rel)))).encode())
    return h.hexdigest()


def main():
    projekt, export, ziel = sys.argv[1:4]
    voriges = sys.argv[4] if len(sys.argv) > 4 else ""
    auf = json.load(open(os.path.join(HIER, "pakete_aufteilung.json"), encoding="utf-8"))
    godot = subprocess.run(["godot", "--version"], capture_output=True, text=True).stdout.strip()

    def paket_von(rel):
        for name, anfang in auf["regeln"]:
            if rel.startswith(anfang):
                return name
        return auf["sonst"]

    with tempfile.TemporaryDirectory() as tmp:
        roh = os.path.join(tmp, "roh")
        with zipfile.ZipFile(export) as z:
            z.extractall(roh)
        alle = sorted(os.path.relpath(os.path.join(o, d), roh) for o, _, ds in os.walk(roh) for d in ds)
        for rel in alle:
            if any(re.search(v, rel) for v in auf["verboten"]):
                ende("Das gehört nicht in ein Paket: " + rel)
            with open(os.path.join(roh, rel), "rb") as f:
                if re.search(rb"-----BEGIN [A-Z ]*PRIVATE KEY-----", f.read()):
                    ende("Privater Schlüssel im Paket: " + rel)
        # Umgewandelte Dateien liegen unter .godot/. Sie gehören in dasselbe Paket wie ihre Quelle.
        gehoert = {}
        for rel in alle:
            if rel.endswith((".import", ".remap")):
                quelle = rel.rsplit(".", 1)[0]
                text = open(os.path.join(roh, rel), encoding="utf-8").read()
                for p in re.findall(r'"res://(\.godot/[^"]+)"', text):
                    gehoert[p] = quelle
        pakete = {}
        for rel in alle:
            quelle = gehoert.get(rel, rel)
            if rel in auf["nie_im_paket"] or quelle in auf["nie_im_paket"]:
                continue
            pakete.setdefault(paket_von(quelle), []).append(rel)

        frueher = {}
        if voriges and os.path.exists(os.path.join(voriges, "quellen.json")):
            frueher = json.load(open(os.path.join(voriges, "quellen.json"), encoding="utf-8"))
        os.makedirs(ziel, exist_ok=True)
        for alt in glob.glob(os.path.join(glob.escape(ziel), "*.pck")):
            os.remove(alt)
        ergebnis, quellen = [], {}
        for name in sorted(pakete):
            q = quellen_summe(projekt, auf, name, paket_von, godot)
            alt = frueher.get(name, {})
            alte_datei = os.path.join(voriges, alt.get("datei", "")) if alt else ""
            wieder = alt.get("quellen") == q and os.path.isfile(alte_datei) and summe(alte_datei) == alt.get("sha256")
            fertig = os.path.join(tmp, name + ".pck")
            if wieder:
                shutil.copy(alte_datei, fertig)
            else:
                liste = os.path.join(tmp, name + ".json")
                with open(liste, "w", encoding="utf-8") as f:
                    json.dump([[r, os.path.join(roh, r)] for r in pakete[name]], f)
                leer = os.path.join(tmp, "leer")
                os.makedirs(leer, exist_ok=True)
                open(os.path.join(leer, "project.godot"), "w").close()
                r = subprocess.run(["godot", "--headless", "--path", leer, "-s", os.path.join(HIER, "pakete_packen.gd"), "--", liste, fertig], capture_output=True, text=True, timeout=300)
                if r.returncode != 0 or not os.path.exists(fertig):
                    ende("Packen von %s ging schief:\n%s%s" % (name, r.stdout, r.stderr))
            s, g = summe(fertig), os.path.getsize(fertig)
            mb = g / 1e6
            if mb >= auf["abbrechen_ab_mb"]:
                ende("Paket %s hat %.1f MB, GitHub nimmt höchstens 100. Neue Regel in pakete_aufteilung.json anlegen, zum Beispiel für ein zweites Bilderpaket." % (name, mb))
            datei = "%s-%s.pck" % (name, s[:12])
            shutil.move(fertig, os.path.join(ziel, datei))
            os.chmod(os.path.join(ziel, datei), 0o644)
            ergebnis.append({"name": name, "datei": datei, "sha256": s, "groesse": g})
            quellen[name] = {"quellen": q, "datei": datei, "sha256": s}
            print("%-8s %7.2f MB  %4d Dateien  %s%s" % (name, mb, len(pakete[name]), datei, "  (unverändert)" if wieder else ""))
            if mb >= auf["warnen_ab_mb"]:
                print("ACHTUNG: Paket %s nähert sich der Grenze von 100 MB. Bald aufteilen." % name)
        for name, inhalt in (("pakete.json", ergebnis), ("quellen.json", quellen)):
            with open(os.path.join(ziel, name), "w", encoding="utf-8") as f:
                json.dump(inhalt, f, indent="\t")


main()
