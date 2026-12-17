"""Rejouer les droits d'une session Kerberos Linux sur des témoins fictifs."""

import argparse
import csv
import io
import os
from pathlib import Path
import re
import secrets
import subprocess
import tempfile

from partages import matrice, salaries


def smb(partage, commande):
    resultat = subprocess.run(
        ["smbclient", "//fic-01.ad.valdore-services.fr/" + partage,
         "--use-kerberos=required", "--client-protection=encrypt", "-c", commande],
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, timeout=30)
    if resultat.returncode == 0 and "NT_STATUS_" not in resultat.stdout:
        return True
    if resultat.returncode and re.search(
            r"tree connect failed: NT_STATUS_ACCESS_DENIED|NT_STATUS_ACCESS_DENIED opening ",
            resultat.stdout):
        return False
    raise RuntimeError(resultat.stdout.strip())


def session():
    sortie = subprocess.check_output(["klist"], env={**os.environ, "LC_ALL": "C"}, text=True)
    identite = re.search(r"^Default principal: (.+)@AD\.VALDORE-SERVICES\.FR$", sortie, re.M)
    if not identite:
        raise SystemExit("Obtenir un ticket Kerberos du domaine de la maquette.")
    return identite[1].lower()


def essayer_ecriture(partage, prefixe, local, contenu):
    """Créer un essai distinct du témoin, le modifier et relire le résultat."""
    essai = prefixe + "essai-" + secrets.token_hex(12) + ".txt"
    envoi = f'put "{local}" {essai}'
    local.write_bytes(contenu)
    if not smb(partage, envoi):
        return False
    try:
        modifie = contenu + b"modification\n"
        local.write_bytes(modifie)
        if not smb(partage, envoi):
            raise SystemExit(f"Modification refusée dans {partage}/{prefixe}")
        local.write_bytes(b"")
        if not smb(partage, f'get {essai} "{local}"') or local.read_bytes() != modifie:
            raise SystemExit(f"Relecture incorrecte dans {partage}/{prefixe}")
        return True
    finally:
        if not smb(partage, "del " + essai):
            raise SystemExit(f"Retrait impossible de {partage}/{essai}")


def tester(args, local):
    table = io.StringIO()
    matrice(salaries(args.csv), table)
    table.seek(0)
    droits = {}
    for ligne in csv.DictReader(table, delimiter=";"):
        compte = ligne.pop("Compte")
        droits[compte] = ligne
    login = session()
    if login not in droits:
        raise SystemExit("Compte absent de la matrice.")
    erreurs = 0
    for dossier, attendu in droits[login].items():
        partage, _, chemin = dossier.partition("/")
        prefixe = chemin + "\\" if chemin else ""
        temoin = prefixe + "recette-" + args.seance + ".txt"
        contenu = f"{args.seance} {dossier}\n".encode()
        if args.preparer:
            auteur = next(u for u, ligne in droits.items() if ligne[dossier] == "RW")
            if auteur == login:
                local.write_bytes(contenu)
                if not smb(partage, f'put "{local}" {temoin}'):
                    raise SystemExit(f"Témoin refusé dans {dossier}")
                print(login, dossier, "témoin déposé")
            continue
        local.write_bytes(b"")
        lecture = smb(partage, f'get {temoin} "{local}"')
        if lecture and local.read_bytes() != contenu:
            raise SystemExit(f"Contenu du témoin inattendu dans {dossier}")
        ecriture = essayer_ecriture(partage, prefixe, local, contenu)
        conforme = (lecture, ecriture) == (attendu != "-", attendu == "RW")
        erreurs += not conforme
        print(login, dossier, attendu, int(lecture), int(ecriture),
              "OK" if conforme else "ECART", sep=";")
    return int(erreurs != 0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path)
    parser.add_argument("seance", help="16 chiffres hexadécimaux, uniques par séance")
    parser.add_argument("--preparer", action="store_true", help="Déposer les témoins du compte")
    args = parser.parse_args()
    if not re.fullmatch("[0-9a-f]{16}", args.seance):
        parser.error("Identifiant de séance incorrect.")
    with tempfile.TemporaryDirectory(dir="/tmp") as tmp:
        raise SystemExit(tester(args, Path(tmp) / "temoin"))
