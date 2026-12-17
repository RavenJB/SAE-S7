"""Comparer les droits POSIX de FIC-01 à la matrice, sans ouvrir de session SMB."""

import csv
import io
import os
import pwd
import socket
import sys
from pathlib import Path

import partages


def tester(login, colonnes, droits):
    nom = "VALDORE\\" + login
    compte = pwd.getpwnam(nom)
    if compte.pw_uid not in range(100000, 1000000):
        raise ValueError("UID hors plage pour " + login)
    os.initgroups(nom, compte.pw_gid)
    os.setgid(compte.pw_gid)
    os.setuid(compte.pw_uid)
    erreurs = 0
    for dossier, droit in zip(colonnes, droits, strict=True):
        chemin = partages.RACINE / dossier
        lecture = os.access(chemin, os.R_OK)
        ecriture = os.access(chemin, os.W_OK)
        traversee = os.access(chemin, os.X_OK)
        observe = (lecture, ecriture, traversee)
        if observe != (droit != "-", droit == "RW", droit != "-"):
            print(login, dossier, droit, observe, flush=True)
            erreurs += 1
    return int(erreurs != 0)


def verifier(csv_ad):
    personnes = partages.salaries(csv_ad)
    partages.verifier(partages.RACINE, partages.acl_attendues(personnes))
    table = io.StringIO()
    partages.matrice(personnes, table)
    table.seek(0)
    lignes = csv.reader(table, delimiter=";")
    _, *colonnes = next(lignes)
    total = 0
    echecs = 0
    sys.stdout.flush()
    for login, *droits in lignes:
        pid = os.fork()
        if not pid:
            # Seul le processus enfant abandonne ses privilèges pour ce compte.
            try:
                code = tester(login, colonnes, droits)
            except (KeyError, OSError, ValueError) as erreur:
                print(login, erreur, file=sys.stderr, flush=True)
                code = 1
            os._exit(code)
        _, statut = os.waitpid(pid, 0)
        if os.waitstatus_to_exitcode(statut) != 0:
            print("ECHEC", login, flush=True)
            echecs += 1
        total += len(colonnes)
    print(total, "combinaisons POSIX,", echecs, "comptes en erreur")
    return int(echecs != 0)


if __name__ == "__main__":
    if socket.gethostname().partition(".")[0].lower() != "fic-01" or os.geteuid() != 0:
        sys.exit("Contrôle réservé à root sur FIC-01.")
    sys.exit(verifier(Path("comptes-fictifs.csv")))
