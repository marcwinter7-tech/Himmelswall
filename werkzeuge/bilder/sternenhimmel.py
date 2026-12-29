"""Kachelbarer Nachthimmel mit Nebel und Sternen für die Sternenkarte.
Aufruf: ~/bl/bin/python werkzeuge/bilder/sternenhimmel.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bilder/sternenhimmel.png")
N = 1024
rng = np.random.default_rng(12)


def wolke(gross):
    a = sum(ndimage.gaussian_filter(rng.normal(size=(N, N)), gross / 2 ** i, mode="wrap") * gross / 2 ** i / 1.8 ** i for i in range(4))
    return (a - a.min()) / (a.max() - a.min())


bild = np.ones((N, N, 3)) * np.array([20, 15, 38]) / 255
for farbe, gross, kraft in (((74, 48, 130), 130, 0.55), ((30, 84, 112), 110, 0.42), ((120, 52, 96), 95, 0.26)):
    w = np.clip((wolke(gross) - 0.48) / 0.42, 0, 1)[..., None] ** 1.5
    bild = bild * (1 - w * kraft) + np.array(farbe) / 255 * w * kraft
sterne = np.zeros((N, N, 3))
for zahl, breit, kraft in ((900, 0.6, 1.1), (180, 1.0, 3.8), (26, 1.7, 13.0)):
    lage = np.zeros((N, N, 3))
    y, x = rng.integers(0, N, zahl), rng.integers(0, N, zahl)
    ton = np.array([[1, 0.95, 0.85], [0.8, 0.88, 1], [0.9, 0.8, 1]])[rng.integers(0, 3, zahl)]
    lage[y, x] = ton * rng.uniform(0.35, 1, (zahl, 1))
    sterne += np.stack([ndimage.gaussian_filter(lage[..., i], breit, mode="wrap") for i in range(3)], -1) * kraft * 2.4
bild = np.clip(1 - (1 - bild) * (1 - np.clip(sterne, 0, 1)), 0, 1)
Image.fromarray((bild * 255 + rng.uniform(0, 1, bild.shape)).clip(0, 255).astype(np.uint8), "RGB").save(ZIEL)
