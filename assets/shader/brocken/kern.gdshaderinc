// Gemeinsamer Kern für Brocken mit eigenem Bewegungssystem (Anleitung: docs/BROCKEN_BEWEGUNG.md).
// Hier stehen nur die Werte, die jede Figur je Bild bekommt, und Rechenhelfer. Wie sich eine Art bewegt,
// steht in ihrer eigenen Datei ART.gdshaderinc in der Funktion bewegen(). Figur und Umriss binden dieselbe Datei ein
// und bewegen sich deshalb immer genau gleich.
// Godot erlaubt 16 Plätze je Shader (0 bis 15), jeder fasst bis zu vier Zahlen. Die Plätze 7 bis 15 sind frei für die einzelne Art.
instance uniform vec4 lauf : instance_index(0) = vec4(0.0); // x Takt (Schrittphase, Bogenmaß), y Gang 0 steht..1 läuft, z Kurvenlage (Bogenmaß), w Eigenart 0..1, je Brocken fest
instance uniform vec4 stoss : instance_index(1) = vec4(0.0); // Feder des Körpers nach Treffern: x kippt seitlich, y staucht (unter 0) oder streckt, z kippt nach vorn (unter 0 nach hinten), w Taumeln 0..1
instance uniform vec4 nach : instance_index(2) = vec4(0.0); // weiche Feder für alles Lockere (Moos, Gras, Pilze): xyz in Metern am Modell, w frei
instance uniform vec4 tat : instance_index(3) = vec4(0.0, 1.0, 0.0, 1.0); // x Hieb 0..1 über den ganzen Ablauf (0 = keiner), y Seite -1 links, 1 rechts, z Wurfarm 0..1, w Stein in der Hand
instance uniform vec4 wesen : instance_index(4) = vec4(1.0, 0.0, 0.0, 0.0); // x Auftauchen 0..1 (1 = ganz da), y Tod 0..1 (1 = platzt), z Todesart, w Ruhe-Uhr in Sekunden
instance uniform vec4 miene : instance_index(5) = vec4(0.0); // x Lid 0 offen..1 zu, y Blick seitlich -1..1, z Maul 0..1 offen, w Brauen -1 grimmig..1 erschrocken
instance uniform vec4 zustand : instance_index(6) = vec4(0.0, 0.0, 1.0, 0.0); // x Blitz bei Treffern, y Feuer, z Panzerplatte dran, w frei

mat3 dreh_x(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 dreh_y(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 dreh_z(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

// 0..1 mit weichem Anlauf und Auslauf zwischen a und b
float weich(float a, float b, float x) { return smoothstep(a, b, x); }
// Schießt über das Ziel hinaus und federt zurück (x von 0 bis 1)
float ueber(float x) { float y = clamp(x, 0.0, 1.0) - 1.0; return 1.0 + 3.2 * y * y * y + 2.2 * y * y; }
// Buckel: 0 bei x = 0 und x = 1, 1 in der Mitte
float buckel(float x) { return sin(3.14159 * clamp(x, 0.0, 1.0)); }
// Schwingt nach einem Schlag aus (x ab 0 aufwärts)
float nachhall(float x, float tempo, float ruhe) { return x <= 0.0 ? 0.0 : sin(x * tempo) * exp(-x * ruhe); }

// Der Splitter darf sich höchstens um "frei" von seinem Platz entfernen, sonst träfe man ihn nicht mehr dort, wo man ihn sieht
vec3 begrenzt(vec3 weg, float frei) { float l = length(weg); return l > frei ? weg * (frei / l) : weg; }
