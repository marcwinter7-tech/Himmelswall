#!/usr/bin/env python3
"""Schlechte Leitung zum Testen: reicht UDP-Pakete mit Verzögerung, Schwankung und Verlust weiter.
Aufruf: holperleitung.py HIER DORT [VERZÖGERUNG_MS SCHWANKUNG_MS VERLUST_PROZENT]"""
import heapq, random, select, socket, sys, time

hier, dort = int(sys.argv[1]), int(sys.argv[2])
zeit, schwankung, verlust = (float(x) for x in (sys.argv[3:6] or (15, 5, 3)))
vorn = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
vorn.bind(("127.0.0.1", hier))
hinten, wer = {}, {}  # Anrufer: eigener Ausgang und zurück
warten, nummer = [], 0
while True:
    bis = max(0.0, warten[0][0] - time.monotonic()) if warten else 1.0
    for s in select.select([vorn, *wer], [], [], bis)[0]:
        try:
            daten, von = s.recvfrom(65536)
        except ConnectionError:
            continue
        if s is vorn:
            if von not in hinten:
                hinten[von] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                wer[hinten[von]] = von
            weiter = (hinten[von], ("127.0.0.1", dort))
        else:
            weiter = (vorn, wer[s])
        if random.random() * 100 >= verlust:
            nummer += 1
            heapq.heappush(warten, (time.monotonic() + max(0.0, zeit + random.uniform(-schwankung, schwankung)) / 1000, nummer, daten, *weiter))
    while warten and warten[0][0] <= time.monotonic():
        _, _, daten, s, ziel = heapq.heappop(warten)
        s.sendto(daten, ziel)
