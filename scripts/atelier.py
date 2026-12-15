#!/usr/bin/env python3
"""Atelier : sert le configurateur web et recompile le cadran à la demande.

    scripts/atelier.py              # puis ouvrir http://127.0.0.1:8255/
    scripts/atelier.py --port 9000 --sans-navigateur

Le bouton « Recompiler » du configurateur envoie les réglages choisis (et l'image
de fond convertie, si elle a été choisie). L'atelier :
  1. écrit resources/drawables/fond.png (l'ancien est gardé dans bin/fond-precedent.png) ;
  2. génère source/Atelier.mc : réglages appliqués une fois au démarrage du cadran ;
  3. lance scripts/build.sh pour chaque montre demandée ;
  4. propose ensuite le téléchargement des .prg, l'installation sur la montre
     (scripts/install.sh) et, si le simulateur Connect IQ démarre sur ce système,
     l'ouverture dans le simulateur.

N'écoute que sur 127.0.0.1 et refuse les requêtes venant d'un autre site.
Bibliothèque standard uniquement.
"""
import argparse
import base64
import datetime
import json
import mimetypes
import os
import re
import shutil
import struct
import subprocess
import threading
import webbrowser
import xml.etree.ElementTree as ET
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

RACINE = Path(__file__).resolve().parent.parent
FOND = RACINE / "resources/drawables/fond.png"
ATELIER_MC = RACINE / "source/Atelier.mc"
PROPRIETES = RACINE / "resources/properties/properties.xml"
MANIFESTE = RACINE / "manifest.xml"
BIN = RACINE / "bin"
TAILLE = 260
MAX_CORPS = 4 * 1024 * 1024
verrou = threading.Lock()   # une compilation à la fois


# ---------- informations sur le projet ----------
def appareils():
    ns = {"iq": "http://www.garmin.com/xml/connectiq"}
    return [p.get("id") for p in ET.parse(MANIFESTE).getroot().iterfind(".//iq:product", ns)]


def proprietes():
    """{id: type} des propriétés déclarées (seules celles-ci sont acceptées)."""
    return {p.get("id"): p.get("type") for p in ET.parse(PROPRIETES).getroot().iter("property")}


def sdk_bin():
    env = os.environ.get("SDK_BIN")
    if env:
        return Path(env)
    sdks = sorted((Path.home() / ".Garmin/ConnectIQ/Sdks").glob("*/bin/monkeyc"),
                  key=lambda p: [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", str(p))])
    return sdks[-1].parent if sdks else None


def simulateur_utilisable():
    b = sdk_bin()
    if not b or not (b / "simulator").exists():
        return False
    r = subprocess.run(["ldd", str(b / "simulator")], capture_output=True, text=True)
    return "not found" not in r.stdout


# ---------- validation ----------
def valider_proprietes(props):
    connues = proprietes()
    propres = {}
    for cle, val in props.items():
        if cle not in connues:
            raise ValueError(f"réglage inconnu : {cle}")
        attendu = connues[cle]
        if attendu == "number" and (isinstance(val, bool) or not isinstance(val, int) or not 0 <= val < 100):
            raise ValueError(f"{cle} : nombre attendu")
        if attendu == "boolean" and not isinstance(val, bool):
            raise ValueError(f"{cle} : booléen attendu")
        propres[cle] = val
    return propres


def decoder_png(data_url):
    """Décode une image PNG en data URL et vérifie sa taille (260×260)."""
    m = re.fullmatch(r"data:image/png;base64,([A-Za-z0-9+/=]+)", data_url or "")
    if not m:
        raise ValueError("image : PNG attendu")
    png = base64.b64decode(m.group(1))
    if png[:8] != b"\x89PNG\r\n\x1a\n" or png[12:16] != b"IHDR":
        raise ValueError("image : fichier PNG invalide")
    largeur, hauteur = struct.unpack(">II", png[16:24])
    if (largeur, hauteur) != (TAILLE, TAILLE):
        raise ValueError(f"image : {largeur}×{hauteur} au lieu de {TAILLE}×{TAILLE}")
    return png


# ---------- génération ----------
def ecrire_atelier(props):
    stamp = datetime.datetime.now().isoformat(timespec="seconds")

    def mc(v):
        return ("true" if v else "false") if isinstance(v, bool) else str(v)

    lignes = ",\n".join(f'        "{k}" => {mc(v)}' for k, v in sorted(props.items()))
    ATELIER_MC.write_text(f'''import Toybox.Lang;

// Réglages choisis dans le configurateur web et appliqués une fois au démarrage du cadran.
// Fichier régénéré par scripts/atelier.py (bouton « Recompiler »). Vide : aucun effet.
module Atelier {{
    const STAMP = "{stamp}";
    const VALUES = {{
{lignes}
    }};
}}
''', encoding="utf-8")
    return stamp


def compiler(props, image, montres):
    journal = []
    if image is not None:
        BIN.mkdir(exist_ok=True)
        if FOND.exists():
            shutil.copy2(FOND, BIN / "fond-precedent.png")
        FOND.write_bytes(image)
        journal.append(f"Image de fond écrite : {FOND.relative_to(RACINE)} (ancienne : bin/fond-precedent.png)")
    stamp = ecrire_atelier(props)
    journal.append(f"Réglages écrits : {ATELIER_MC.relative_to(RACINE)} (estampille {stamp})")
    fichiers, ok = [], True
    for d in montres:
        journal.append(f"\n$ scripts/build.sh {d}")
        r = subprocess.run([str(RACINE / "scripts/build.sh"), d], cwd=RACINE,
                           capture_output=True, text=True, timeout=600)
        sortie = "\n".join(l for l in (r.stdout + r.stderr).splitlines() if "container type" not in l)
        journal.append(sortie.strip())
        if r.returncode == 0:
            fichiers.append(f"bin/GrilleJauges-{d}.prg")
        else:
            ok = False
    return {"ok": ok, "journal": "\n".join(journal), "fichiers": fichiers, "stamp": stamp}


def executer(commande, timeout=120):
    r = subprocess.run(commande, cwd=RACINE, capture_output=True, text=True, timeout=timeout)
    return {"ok": r.returncode == 0, "journal": (r.stdout + r.stderr).strip()}


def lancer_simulateur(montre):
    b = sdk_bin()
    prg = BIN / f"GrilleJauges-{montre}.prg"
    if not prg.exists():
        return {"ok": False, "journal": f"{prg.name} absent : recompiler d'abord."}
    if subprocess.run(["pgrep", "-x", "simulator"], capture_output=True).returncode != 0:
        subprocess.Popen([str(b / "simulator")], cwd=RACINE, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
    # monkeydo attend que le simulateur accepte la connexion ; on le laisse tourner en tâche de fond
    subprocess.Popen([str(b / "monkeydo"), str(prg), montre], cwd=RACINE, stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL, start_new_session=True)
    return {"ok": True, "journal": f"Simulateur lancé avec {prg.name} ({montre})."}


# ---------- serveur ----------
class Atelier(BaseHTTPRequestHandler):
    server_version = "Atelier"

    def log_message(self, fmt, *args):
        pass

    def hote_autorise(self):
        hote = (self.headers.get("Host") or "").split(":")[0]
        if hote not in ("127.0.0.1", "localhost"):
            return False
        origine = self.headers.get("Origin")
        return origine is None or urlparse(origine).hostname in ("127.0.0.1", "localhost")

    def repondre(self, code, corps, type_="application/json; charset=utf-8"):
        if isinstance(corps, (dict, list)):
            corps = json.dumps(corps, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", type_)
        self.send_header("Content-Length", str(len(corps)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(corps)

    def do_GET(self):
        if not self.hote_autorise():
            return self.repondre(403, {"erreur": "hôte refusé"})
        chemin = urlparse(self.path).path
        if chemin in ("/", "/configurateur", "/configurateur/"):
            self.send_response(302)
            self.send_header("Location", "/configurateur/index.html")
            return self.end_headers()
        if chemin == "/api/etat":
            b = sdk_bin()
            return self.repondre(200, {
                "atelier": True, "appareils": appareils(),
                "sdk": b.parent.name if b else None,
                "simulateur": simulateur_utilisable(),
            })
        # fichiers servis : configurateur, image de fond, .prg compilés
        permis = re.fullmatch(r"/(configurateur/[\w.-]+|resources/drawables/fond\.png|bin/GrilleJauges-\w+\.prg)", chemin)
        f = RACINE / chemin.lstrip("/")
        if not permis or not f.is_file():
            return self.repondre(404, {"erreur": "introuvable"})
        type_ = mimetypes.guess_type(f.name)[0] or "application/octet-stream"
        if type_.startswith("text/"):
            type_ += "; charset=utf-8"
        self.repondre(200, f.read_bytes(), type_)

    def do_POST(self):
        if not self.hote_autorise():
            return self.repondre(403, {"erreur": "hôte refusé"})
        if not (self.headers.get("Content-Type") or "").startswith("application/json"):
            return self.repondre(415, {"erreur": "JSON attendu"})
        taille = int(self.headers.get("Content-Length") or 0)
        if taille > MAX_CORPS:
            return self.repondre(413, {"erreur": "requête trop grosse"})
        try:
            req = json.loads(self.rfile.read(taille) or b"{}")
            chemin = urlparse(self.path).path
            connus = appareils()
            montres = req.get("appareils") or connus
            if any(m not in connus for m in montres):
                raise ValueError("appareil inconnu")
            if chemin == "/api/compiler":
                props = valider_proprietes(req.get("proprietes") or {})
                image = decoder_png(req["image"]) if req.get("image") else None
                if not verrou.acquire(blocking=False):
                    return self.repondre(409, {"erreur": "une compilation est déjà en cours"})
                try:
                    return self.repondre(200, compiler(props, image, montres))
                finally:
                    verrou.release()
            if chemin == "/api/installer":
                return self.repondre(200, executer([str(RACINE / "scripts/install.sh"), montres[0]]))
            if chemin == "/api/simulateur":
                if not simulateur_utilisable():
                    raise ValueError("le simulateur ne démarre pas sur ce système (SDK 9.3.1 requis)")
                return self.repondre(200, lancer_simulateur(montres[0]))
            return self.repondre(404, {"erreur": "introuvable"})
        except (ValueError, KeyError, json.JSONDecodeError) as e:
            return self.repondre(400, {"ok": False, "erreur": str(e)})
        except subprocess.TimeoutExpired:
            return self.repondre(504, {"ok": False, "erreur": "délai dépassé"})


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--port", type=int, default=8255)
    p.add_argument("--sans-navigateur", action="store_true")
    a = p.parse_args()
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), Atelier)
    url = f"http://127.0.0.1:{a.port}/"
    print(f"Atelier : {url}  (Ctrl+C pour arrêter)")
    if not a.sans_navigateur:
        threading.Timer(0.5, lambda: webbrowser.open(url)).start()
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
