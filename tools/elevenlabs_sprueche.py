"""
Erzeugt Sprüche (Kill-/Spott-Sprüche) für back2uo mit ElevenLabs.
Gleiche Stimmen wie elevenlabs_artillerie.py, geschrien wie im Gefecht, aber ohne
Gefechtslärm und ohne Funkeffekt. Braucht nur Python 3 (keine Zusatzpakete).
Einbau ins Spiel (MP3 + Aliase Taunt_<NATION>): tools/elevenlabs_einbauen.py

Jeder Spruch wird von allen vier Nationen (ge, ru, uk, us) mit deren Stimme und
Akzent gesprochen: 4 x 30 = 120 Dateien.

Start:  python elevenlabs_sprueche.py              (alles)
        python elevenlabs_sprueche.py ge us        (nur bestimmte Nationen)
        python elevenlabs_sprueche.py 5 12 30      (nur bestimmte Sprüche)
        python elevenlabs_sprueche.py ru 7         (Kombination)
        python elevenlabs_sprueche.py --neu        (vorhandene Dateien überschreiben)
Vorhandene Dateien werden sonst übersprungen (spart Credits).
Der API-Key wird aus der Umgebungsvariable ELEVENLABS_API_KEY gelesen
oder beim Start abgefragt (wird nirgends gespeichert).

Ergebnis: Ordner "elevenlabs_sprueche/<nation>/spruch_XX.wav" neben diesem Skript,
WAV 16 bit mono 22050 Hz, trocken (ohne Funk).
"""
import os, sys, json, wave, getpass, urllib.request, urllib.error

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "elevenlabs_sprueche")

# Dieselben Stimmen wie im Artillerie-Skript (dort die "funk"-Stimme)
STIMMEN = {
    "us": "T4JYj8g4Yt1SnxRiLUGt",   # Callum - rau, amerikanisch
    "uk": "KuwfukQRgyhDNWOWyp4L",   # Daniel - britisch, förmlich
    "ru": "7InD0kJuLy6YlaCLQ91u",   # Vishnevski - tiefer Bariton (Library)
    "ge": "12KNXvzTvLd0HeRSBkqk",   # Adrian - sachlich (Library)
}

# eleven_v3 versteht die Tags in [eckigen Klammern]. stability nur 0.0 / 0.5 / 1.0.
# 0.5 (Natural): ruhiger, gleichmäßiger Vortrag, passt zu trockenen Sprüchen.
MODELL = "eleven_v3"
EINSTELLUNGEN = {"stability": 0.5, "similarity_boost": 0.8, "use_speaker_boost": True}

AKZENT = {
    "us": "[American accent]",
    "uk": "[British accent]",
    "ru": "[Russian accent]",
    "ge": "[German accent]",
}

# Vortrag je Kategorie - alle geschrien wie mitten im Gefecht, ohne Lärm-/Funk-Tags
STIL = {
    "trocken":   "[shouting] [battlefield] [out of breath] [dry] [sarcastic]",
    "militaer":  "[shouting] [battlefield] [urgent] [military] [commanding]",
    "frech":     "[shouting] [battlefield] [adrenaline] [smug] [taunting]",
}

# Nummer -> (Stil, Text)
SPRUECHE = {
    # 1. Trocken / sarkastisch
    1: ("trocken",  "Der Krieg ist vorbei. Zumindest für dich."),
    2: ("trocken",  "Das war wohl dein letzter Einsatz."),
    3: ("trocken",  "Hättest du mal lieber Urlaub genommen."),
    4: ("trocken",  "War ein netter Versuch, Kamerad."),
    5: ("trocken", "Das ging jetzt schneller als gedacht."),
    6: ("trocken", "Heute läuft es wohl nicht für dich."),
    7: ("trocken", "Schlechter Zeitpunkt für einen Spaziergang."),
    8: ("trocken", "Du hast dir den Feierabend anders vorgestellt."),
    # 2. Militärischer WW2-Stil
    9: ("militaer", "Melde: Ziel neutralisiert!"),
    10: ("militaer", "Einer weniger, der uns den Tag vermiest."),
    11: ("militaer", "Die Front ist wieder ein Stück sicherer."),
    12: ("militaer", "Du hast tapfer gekämpft. Aber eben nicht gut genug."),
    13: ("militaer", "Der Sektor ist wieder unter Kontrolle."),
    14: ("militaer", "Feindkontakt beendet. Weiter vorrücken!"),
    15: ("militaer", "Melde: Widerstand gebrochen!"),
    16: ("militaer", "Der Auftrag ist erfüllt, Kamerad."),
    # 3. Freche Sprüche mit Augenzwinkern
    17: ("frech", "Du hättest wirklich früher aufgeben sollen."),
    18: ("frech", "Das war jetzt aber nicht dein bester Tag."),
    19: ("frech", "Ich hätte dir ja noch eine Chance gegeben."),
    20: ("frech", "Das nächste Mal bleibst du besser zu Hause."),
    21: ("frech", "Du hättest besser in Deckung bleiben sollen."),
    22: ("frech", "Das war knapp. Für mich zumindest nicht."),
    23: ("frech", "Du hast mich fast beeindruckt."),
    24: ("frech", "Nächstes Mal bringst du besser Verstärkung mit."),
}

def prompt(nation, stil, text):
    return " ".join([STIL[stil], AKZENT[nation], text])

def auswahl(args):
    """Teilt die Argumente in Nationen, Spruchnummern und --neu auf; leer heißt: alle."""
    neu = "--neu" in args
    args = [a.lower() for a in args if a != "--neu"]
    nationen, nummern = [], []
    for a in args:
        if a in STIMMEN:
            nationen.append(a)
        elif a.isdigit() and int(a) in SPRUECHE:
            nummern.append(int(a))
        else:
            sys.exit(f"Unbekannte Auswahl: {a} (Nationen: {', '.join(STIMMEN)}; "
                     f"Sprüche: 1-{max(SPRUECHE)})")
    return nationen or list(STIMMEN), nummern or list(SPRUECHE), neu

def main():
    nationen, nummern, neu = auswahl(sys.argv[1:])
    key = os.environ.get("ELEVENLABS_API_KEY") or getpass.getpass("ElevenLabs API-Key: ").strip()
    for nation in nationen:
        ordner = os.path.join(OUT, nation)
        os.makedirs(ordner, exist_ok=True)
        for nr in nummern:
            stil, text = SPRUECHE[nr]
            ziel = os.path.join(ordner, f"spruch_{nr:02d}.wav")
            if os.path.exists(ziel) and not neu:
                print("--", ziel, "(vorhanden)")
                continue
            url = (f"https://api.elevenlabs.io/v1/text-to-speech/{STIMMEN[nation]}"
                   "?output_format=pcm_22050")
            body = json.dumps({"text": prompt(nation, stil, text), "model_id": MODELL,
                               "language_code": "de",
                               "voice_settings": EINSTELLUNGEN}).encode()
            req = urllib.request.Request(url, data=body, headers={
                "xi-api-key": key, "Content-Type": "application/json"})
            try:
                pcm = urllib.request.urlopen(req, timeout=60).read()
            except urllib.error.HTTPError as e:
                sys.exit(f"Fehler bei {nation}/spruch_{nr:02d}: "
                         f"{e.code} {e.read().decode(errors='replace')}")
            with wave.open(ziel, "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050)
                w.writeframes(pcm)
            print("OK", ziel)
    print("Fertig:", OUT)

if __name__ == "__main__":
    main()
