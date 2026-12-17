"""Tests hors ligne de la recette FIC-01. Aucun appel réseau ni compte requis."""

import csv
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch


RACINE = Path(__file__).resolve().parents[1]
KIT = RACINE / "livrables/configs/fic-01"
CSV = RACINE / "scripts/ad/comptes-fictifs.csv"
sys.path.insert(0, str(KIT))
import partages
import recette


class Matrice(unittest.TestCase):
    def test_reference(self):
        sortie = io.StringIO()
        partages.matrice(partages.salaries(CSV), sortie)
        self.assertEqual(sortie.getvalue(), (KIT / "droits-attendus.csv").read_text(encoding="utf-8"))

    def test_nouvelle_arrivee(self):
        with tempfile.TemporaryDirectory() as dossier:
            copie = Path(dossier) / "recette.csv"
            copie.write_bytes(CSV.read_bytes().rstrip() + b"\nAlix;Recette;Communication;;Non\n")
            sortie = io.StringIO()
            partages.matrice(partages.salaries(copie), sortie)
        sortie.seek(0)
        lignes = list(csv.DictReader(sortie, delimiter=";"))
        self.assertEqual(len(lignes), 26)
        for ligne in lignes:
            titulaire = ligne["Compte"] == "alix.recette"
            self.assertEqual(ligne["Personnels/alix.recette"], "RW" if titulaire else "-")
            if titulaire:
                self.assertEqual({k for k, v in ligne.items() if v in ("RW", "RO")},
                                 {"Commun", "Communication", "Personnels/alix.recette"})


class EssaiEcriture(unittest.TestCase):
    def setUp(self):
        dossier = tempfile.TemporaryDirectory()
        self.addCleanup(dossier.cleanup)
        self.local = Path(dossier.name) / "fichier"
        self.contenu = b"contenu initial\n"
        self.envois = []

    def essai(self):
        return recette.essayer_ecriture("RH-Paie", "", self.local, self.contenu)

    def test_modification_et_suppression_du_seul_essai(self):
        def simuler(partage, commande):
            self.assertEqual(partage, "RH-Paie")
            if commande.startswith("put "):
                self.envois.append(self.local.read_bytes())
            elif commande.startswith("get "):
                self.assertEqual(self.local.read_bytes(), b"")
                self.local.write_bytes(self.envois[-1])
            return True

        with patch.object(recette, "smb", side_effect=simuler) as smb:
            self.assertTrue(self.essai())
        commandes = [appel.args[1] for appel in smb.call_args_list]
        nom = commandes[0].split()[-1]
        self.assertRegex(nom, r"^essai-[0-9a-f]{24}\.txt$")
        self.assertEqual(commandes, [f'put "{self.local}" {nom}'] * 2 +
                         [f'get {nom} "{self.local}"', "del " + nom])
        self.assertEqual(self.envois[0], self.contenu)
        self.assertNotEqual(*self.envois)

    def test_creation_refusee_sans_suppression(self):
        with patch.object(recette, "smb", return_value=False) as smb:
            self.assertFalse(self.essai())
        smb.assert_called_once()

    def test_nettoyage_meme_si_la_modification_ou_la_relecture_echoue(self):
        for reponses, diagnostic in (([True, False, True], "Modification"),
                                     ([True, True, True, True], "Relecture")):
            with self.subTest(diagnostic), patch.object(recette, "smb", side_effect=reponses) as smb:
                with self.assertRaisesRegex(SystemExit, diagnostic):
                    self.essai()
                self.assertTrue(smb.call_args.args[1].startswith("del essai-"))


if __name__ == "__main__":
    unittest.main()
