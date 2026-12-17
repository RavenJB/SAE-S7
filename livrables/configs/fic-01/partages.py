"""Matrice hors ligne et initialisation des ACL du serveur membre FIC-01."""

import argparse
import csv
import os
from pathlib import Path
import re
import socket
import subprocess
import sys
import tempfile


RACINE = Path("/srv/samba")
SERVICES = ("Commercial", "Conseil", "Communication", "Direction")
RH = "Administration-RH-Finance"
PROJETS = ("A-001", "B-001")
HORS_SALARIES = ("adm-ines.rivet", "svc-ldap-pfsense", "svc-ldap-modoboa", "svc-ldap-zabbix")


def salaries(fichier):
    personnes = {}
    with fichier.open(encoding="utf-8-sig", newline="") as source:
        for ligne in csv.DictReader(source, delimiter=";"):
            login = (ligne["Prenom"] + "." + ligne["Nom"]).lower()
            service = ligne["Service"]
            projets = ligne["Projets"].split(",") if ligne["Projets"] else []
            if (not re.fullmatch(r"[a-z]+(?:-[a-z]+)*\.[a-z]+(?:-[a-z]+)*", login)
                    or len(login) > 20 or login in personnes or login == "ines.rivet"
                    or login in HORS_SALARIES
                    or service not in (*SERVICES, RH, "Informatique")
                    or (projets and service not in ("Commercial", "Conseil"))
                    or not set(projets).issubset(PROJETS) or len(set(projets)) != len(projets)):
                raise ValueError(f"Ligne AD invalide ou dupliquée pour {login}")
            personnes[login] = (service, projets)
    if len(personnes) < 20:
        raise ValueError("CSV AD incomplet")
    # Compte courant du binôme support, ajouté hors CSV par New-ValdoreUsers.ps1.
    personnes["ines.rivet"] = ("Informatique", [])
    return personnes


def matrice(personnes, sortie):
    """Les attentes du §3.2 sont indépendantes des ACL effectivement installées."""
    table = csv.writer(sortie, delimiter=";", lineterminator="\n")
    dossiers = ["Commun", *SERVICES, "RH-Paie", *("Projets/" + p for p in PROJETS),
                *("Personnels/" + u for u in personnes)]
    table.writerow(["Compte", *dossiers])
    for login, (service, projets) in personnes.items():
        droits = ["RW" if service == s else "-" for s in SERVICES]
        droits.append({RH: "RW", "Direction": "RO"}.get(service, "-"))
        for projet in PROJETS:
            droits.append(("-" if projet not in projets else
                           "RW" if service == "Conseil" else "RO"))
        droits.extend("RW" if login == u else "-" for u in personnes)
        table.writerow([login, "RW", *droits])
    for login in HORS_SALARIES:
        table.writerow([login] + ["-"] * len(dossiers))


def acl_attendues(personnes):
    import grp
    import pwd

    def identite(nom, utilisateur=False):
        compte = "VALDORE\\" + nom
        numero = (pwd.getpwnam(compte).pw_uid if utilisateur
                  else grp.getgrnam(compte).gr_gid)
        if not 100000 <= numero <= 999999:
            raise ValueError(f"Vérifier idmap pour {nom}")
        return ("user:" if utilisateur else "group:") + str(numero)

    def groupe(nom, droit="RW"):
        return identite(f"DL_{nom}_{droit}") + (":rwx" if droit == "RW" else ":r-x")

    # Les deux répertoires parents sont consultables, jamais modifiables par les salariés.
    plan = {"Commun": [groupe("COMMUN")], "Personnels": [identite("DL_COMMUN_RW") + ":r-x"],
            "RH-Paie": [groupe("RH_PAIE"), groupe("RH_PAIE", "RO")], "Projets": []}
    for nom in SERVICES:
        plan[nom] = [groupe(nom.upper())]
    for projet in PROJETS:
        plan["Projets/" + projet] = [groupe(projet), groupe(projet, "RO")]
        for droit in ("RW", "RO"):
            plan["Projets"].append(identite(f"DL_{projet}_{droit}") + ":r-x")
    for login in personnes:
        plan["Personnels/" + login] = [identite(login, True) + ":rwx"]
    return plan


def installer(plan):
    if os.path.lexists(RACINE):
        sys.exit(f"{RACINE} existe déjà. Utiliser verifier sans écraser les données.")
    with tempfile.TemporaryDirectory(dir=RACINE.parent, prefix=".fic-01-") as depot:
        for nom, entrees in plan.items():
            dossier = Path(depot) / nom
            dossier.mkdir(mode=0o700)
            acl = ["user::rwx", "group::---", "other::---", *entrees]
            if nom not in ("Projets", "Personnels"):
                acl.extend(["default:" + a for a in acl])
            subprocess.run(["setfacl", "--set", ",".join(acl), dossier], check=True)
        verifier(Path(depot), plan)
        # La totalité de l'arbre reste privée jusqu'au contrôle des droits.
        os.chmod(depot, 0o711)
        os.rename(depot, RACINE)


def verifier(racine, plan):
    if racine.is_symlink() or racine.stat().st_uid != 0 or racine.stat().st_mode & 0o022:
        sys.exit(f"Racine inattendue : {racine}")
    for nom, entrees in plan.items():
        dossier = racine / nom
        if dossier.is_symlink() or not dossier.is_dir() or dossier.stat().st_uid != 0:
            sys.exit(f"Dossier inattendu : {nom}")
        acl = {"user::rwx", "group::---", "other::---", *entrees}
        acl.add("mask::r-x" if nom in ("Projets", "Personnels") else "mask::rwx")
        if nom not in ("Projets", "Personnels"):
            acl |= {"default:" + a for a in acl}
        actuel = subprocess.check_output(["getfacl", "-cpn", dossier], text=True)
        if set(actuel.strip().splitlines()) != acl:
            sys.exit(f"ACL différente sur {nom}. Contrôler avant toute correction.")
    print(f"{len(plan)} dossiers vérifiés, ACL d'accès et d'héritage conformes.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("matrice", "installer", "verifier"))
    parser.add_argument("csv", type=Path)
    args = parser.parse_args()
    personnes = salaries(args.csv)
    if args.action == "matrice":
        matrice(personnes, sys.stdout)
        return
    if socket.gethostname().split(".")[0].lower() != "fic-01" or os.geteuid() != 0:
        sys.exit("Exécuter en tant que root sur FIC-01 uniquement.")
    subprocess.run(["net", "ads", "testjoin"], check=True)
    if subprocess.check_output(["wbinfo", "--own-domain"], text=True).strip() != "VALDORE":
        sys.exit("Domaine Winbind inattendu.")
    plan = acl_attendues(personnes)
    if args.action == "installer":
        installer(plan)
    else:
        verifier(RACINE, plan)


if __name__ == "__main__":
    main()
