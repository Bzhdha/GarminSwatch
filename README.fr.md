# Grille Jauges Saison

*[English version](README.md)*

Cadran Connect IQ pour **Garmin Forerunner 255 Music** (et Forerunner 255), réglable directement sur la montre :
7 écrans, 38 données au choix, couleurs d'accent et de jauges, petit symbole de saison, prévision barométrique.

Le dépôt contient aussi un **configurateur** web (`configurateur/index.html`) : aperçu des réglages, conversion d'une image en fond de cadran et, lancé par `scripts/atelier.py`, recompilation du cadran avec ces réglages.

> Ce dépôt contenait auparavant le cadran « Swatch ». Son code reste disponible dans l'historique Git (commit `e7ae25a` et antérieurs).

---

## Ce que fait le cadran

### Écrans

| Écran | Emplacements réglables |
|---|---|
| **Grille + jauges** (par défaut) | arc gauche, arc droit, au-dessus de l'heure, 4 cases |
| Essentiel | haut, bas gauche, bas droite |
| Jauges | arc gauche, arc droit, haut, bas |
| Grille | 4 cases |
| Épuré | bas |
| Analogique | haut, gauche, droite, bas |
| Analog. jauge | arc bas, haut, bas |

Tous les écrans affichent en haut une **icône de batterie à 4 segments** (un segment par tranche de 25 %, rouge sous 15 %).

Les emplacements sont partagés entre écrans : la donnée choisie pour « bas gauche » de Grille + jauges est aussi le « bas » de Jauges et d'Épuré.

### Données disponibles

| Catégorie | Données |
|---|---|
| Santé | Body Battery, fréquence cardiaque, stress, oxymètre (SpO₂), respiration, score de sommeil |
| Activité du jour | pas, calories, minutes intensives, étages montés / descendus, distance, dénivelé + / −, barre d'inactivité |
| Entraînement | temps de récupération, VO2 max, statut d'entraînement (abrégé : PIC, PROD, MAIN, RÉCU, NPRO, DÉSE, SURM, TENS), prédictions 5 km / 10 km / semi / marathon, distance course et vélo de la semaine |
| Environnement | météo actuelle, météo de demain, mini / maxi du jour, lever / coucher du soleil, altitude, pression au niveau de la mer, tendance de pression sur 3 h, **prévision barométrique** |
| Divers | date, notifications, prochain événement d'agenda, mode nuit, batterie de la montre |

Les arcs n'acceptent que les données exprimables en pourcentage : Body Battery, pas (objectif), stress, batterie, minutes intensives (objectif hebdo), étages (objectif), oxymètre, score de sommeil, barre d'inactivité.

### Prévision barométrique

Méthode **Zambretti** : tendance de pression sur 3 h (corrigée du dénivelé, ≈ 0,12 hPa par mètre), pression au niveau de la mer et saison donnent un pronostic court : Beau, Nuageux, Variable, Mieux, Se gâte, Averses, Pluie, Tempête.

- Affiche `--` pendant une activité chronométrée, avec moins de 2 h d'historique, ou si le dénivelé dépasse 150 m sur 3 h.
- **Alerte orage** : le texte passe en rouge si la pression chute de plus de 4 hPa en 3 h.
- Indication locale à environ 12 h, utile sans téléphone ; elle ne remplace pas une vraie prévision météo.

### Symbole de saison

Fond noir uni (couleurs plus franches) avec un petit dessin en bas, choisi selon la date :

| Période | Symbole |
|---|---|
| 1ᵉʳ décembre – 6 janvier | sapin de Noël |
| 7 janvier – 19 mars | skieur |
| 20 mars – 20 juin | bouquet de fleurs |
| 21 juin – 22 septembre | soleil |
| 23 septembre – 30 novembre | arbre qui perd ses feuilles |

Désactivable dans les réglages. Non dessiné sur l'écran Analog. jauge (la jauge occupe le bas).

### Réglages sur la montre

Maintenir **HAUT (MENU)** › **Cadran de montre** › **Grille Jauges Saison** › **Personnaliser** :

- **Écran** : choix parmi les 7 mises en page (le menu se reconstruit avec les emplacements de l'écran choisi) ;
- un réglage par **emplacement** ;
- **Taille de l'heure** (écran *Grille + jauges* seulement) : Normale, Grande ou Très grande ;
- **Couleur d'accent** (libellés, centre des aiguilles) et **Couleur des jauges** (arcs, batterie) : 11 couleurs de la palette de l'écran MIP ;
- **Fond** : Noir ou Image (l'image `resources/drawables/fond.png` intégrée au cadran, voir « Image de fond ») ;
- **Symbole de saison** : activé / désactivé ;
- **Diagnostic** : liste toutes les données que la montre expose aux cadrans, avec leur valeur du moment.

Les réglages sont enregistrés sur la montre. Un cadran installé à la main (hors Connect IQ Store) ne peut pas être réglé depuis l'application Garmin Connect.

---

## Utiliser le cadran pour soi

Aucune clé ni autorisation Garmin n'est nécessaire : un cadran installé à la main est signé avec une clé RSA que chacun génère sur sa machine. Selon le besoin :

| Je veux… | Il me faut | Comment |
|---|---|---|
| **installer le cadran tel quel** | rien | télécharger le `.prg` de sa montre dans les [releases](https://github.com/Bzhdha/GarminSwatch/releases), le copier dans `GARMIN/Apps`, débrancher la montre |
| **essayer des réglages, convertir une image** | un navigateur | ouvrir `configurateur/index.html` |
| **mon propre fond, mes réglages, recompiler** | Linux, un compte Garmin gratuit | `scripts/installer-prerequis.sh`, puis `scripts/atelier.py` |
| **compiler avec la CI de mon fork** | secrets GitHub dans le fork | voir « Intégration continue » |

Pour recompiler :

- **La clé de signature** `developer_key.der` est créée automatiquement par `scripts/build.sh` (et donc par l'atelier) au premier lancement. Elle n'est enregistrée nulle part chez Garmin.
- **Garder la même clé** pour toutes ses versions : la montre reconnaît alors la mise à jour et garde ses réglages. La sauvegarder, ne jamais la publier.
- **Le compte Garmin** sert seulement à télécharger les définitions des montres dans le SDK Manager ; le SDK lui-même se télécharge sans compte.
- **Fork avec CI** : définir `GARMIN_USERNAME`, `GARMIN_PASSWORD`, `GARMIN_AGREEMENT_HASH` et `GARMIN_DEVELOPER_KEY` (sa propre clé, en base64). Sans `GARMIN_DEVELOPER_KEY`, chaque compilation est signée avec une clé temporaire différente : à éviter pour un cadran qu'on met à jour.
- **Publication sur le Connect IQ Store** : il faut un compte développeur Garmin et un nouvel identifiant d'application (`id` dans `manifest.xml`) ; celui-ci appartient à ce cadran. Inutile pour une installation à la main.

---

## Prérequis

Ubuntu 24.04 ou plus récent. Un script installe et vérifie tout ; il ne demande `sudo` que s'il manque des paquets :

```bash
scripts/installer-prerequis.sh
```

| Élément | Rôle | Obtention par le script |
|---|---|---|
| Java 17 ou plus | compilateur `monkeyc` | paquet `openjdk-21-jre-headless` s'il n'y a pas de Java |
| `openssl`, `curl`, `unzip`, `python3` | clé de signature, téléchargements | paquets |
| WebKitGTK 4.1, libsoup 3, libsecret, libusb | SDK Manager et simulateur | paquets |
| gvfs MTP (`gio`) | copie sur la montre | paquets `gvfs-backends`, `libmtp-runtime` |
| SDK Connect IQ (le plus récent, 9.3.1 testé) | compilateur, simulateur | téléchargé depuis la liste publique de Garmin, **sans compte** |
| Définitions `fr255`, `fr255m` et leurs polices | écran, polices et API de chaque montre | le script ouvre le **SDK Manager** ([developer.garmin.com/connect-iq/sdk](https://developer.garmin.com/connect-iq/sdk/)) : se connecter avec un **compte Garmin** gratuit, onglet **Devices** |
| Pillow (facultatif) | `scripts/convertir-fond.py` | `sudo apt install python3-pil` |

Le simulateur du SDK 9.3.1 démarre directement sur Ubuntu 24.04 et 26.04 ; celui du 9.3.0 exigeait `libwebkit2gtk-4.0`, absente de ces versions.

La clé de signature est créée par `scripts/build.sh` au premier lancement (voir « Utiliser le cadran pour soi »). `developer_key.der` est **privé** et exclu du dépôt (`.gitignore`).

---

## Compiler et installer

```bash
scripts/build.sh            # compile pour fr255m → bin/GrilleJauges-fr255m.prg
scripts/build.sh fr255      # variante Forerunner 255 (sans Music)
scripts/install.sh          # copie sur la montre branchée en USB
```

Puis **débrancher la montre** : elle installe le cadran à la sortie du mode USB. Le choisir ensuite dans **Cadran de montre**.

Équivalent sans les scripts :

```bash
monkeyc -d fr255m -f monkey.jungle -y developer_key.der -o bin/GrilleJauges-fr255m.prg
gio copy bin/GrilleJauges-fr255m.prg "/run/user/$(id -u)/gvfs/mtp:host=091e_<id>/Internal Storage/GARMIN/Apps/GrilleJauges.prg"
```

**Désinstaller** : supprimer `GARMIN/Apps/GrilleJauges.prg` montre branchée, ou retirer le cadran depuis le menu **Cadran de montre**.

**En cas de plantage** (écran « IQ! » sur la montre) : le journal est dans `GARMIN/Apps/LOGS/` (`CIQ_LOG.YML` / `.BAK`).

Les fichiers `.prg` déjà compilés sont joints à chaque [release GitHub](../../releases).

---

## Configurateur web

Deux façons de l'ouvrir :

| | Commande | Possibilités |
|---|---|---|
| **Aperçu seul** | ouvrir `configurateur/index.html` dans un navigateur | réglages, aperçu, conversion d'image, récapitulatif |
| **Atelier** | `scripts/atelier.py`, puis http://127.0.0.1:8255/ | tout l'aperçu, plus **Recompiler avec ces réglages**, installation sur la montre et ouverture dans le simulateur |

- aperçu rond 260×260 px à l'heure courante ;
- les 7 écrans, les données par emplacement, la couleur d'accent, fond noir / blanc / saisonnier / image, 12 h / 24 h ;
- conversion d'une image en fond de cadran (voir ci-dessous) ;
- récapitulatif à copier.

Ouvert seul, c'est un outil de **prévisualisation** : il ne modifie pas la montre. Ses polices et ses valeurs sont des exemples, le rendu réel peut différer légèrement. Il propose les 38 données du cadran, avec les mêmes libellés que sur la montre.

### Recompiler depuis l'atelier

`scripts/atelier.py` sert le configurateur et compile à la demande (Python 3, bibliothèque standard, n'écoute que sur 127.0.0.1). Une fois les réglages satisfaisants, la section **Compiler le cadran** :

1. traduit l'aperçu en réglages de la montre : écran, donnée de chaque emplacement, couleur d'accent (reprise pour les jauges), taille de l'heure, fond (noir, saison, image) ;
2. si une image a été choisie, écrit `resources/drawables/fond.png` (l'ancienne est gardée dans `bin/fond-precedent.png`) ;
3. génère `source/Atelier.mc`, qui contient ces réglages et une estampille ;
4. lance `scripts/build.sh` pour les montres cochées, affiche le journal et propose les `.prg` ;
5. propose **Installer sur la montre** (`scripts/install.sh`, montre branchée en USB) et, si le simulateur Connect IQ démarre sur la machine (SDK 9.3.1 et plus), **Simulateur**.

Une montre **garde ses réglages** quand on réinstalle un cadran : de nouvelles valeurs par défaut ne suffiraient pas. Au démarrage, le cadran compare donc l'estampille d'`Atelier.mc` à celle qu'il a mémorisée et applique les réglages **une seule fois**. On peut ensuite les modifier sur la montre comme d'habitude.

Ce que la montre ne reprend pas : le fond blanc (elle affiche du noir), un thème de saison forcé (elle suit la date), le format 12 h / 24 h (réglage système). La page le signale avant la compilation.

`source/Atelier.mc` et `fond.png` sont des fichiers du dépôt : `git status` montre les changements faits par l'atelier ; les committer pour les garder, `git checkout -- source/Atelier.mc resources/drawables/fond.png` pour revenir en arrière.

### Image de fond

L'écran MIP du Forerunner 255 n'affiche que **64 couleurs** (chaque canal rouge, vert, bleu vaut 00, 55, AA ou FF), dont **4 gris**. Une photo doit donc être convertie avant de servir de fond.

Garmin ne permet pas d'envoyer une image à un cadran installé à la main : l'image est **intégrée au cadran à la compilation**. Le cadran en fournit une par défaut (ciel de nuit).

1. Dans le configurateur, **Fond › Image**, puis **Choisir une image…**.
2. Régler la conversion ; l'aperçu montre le résultat exact, pixel pour pixel :
   - **64 couleurs** ou **4 niveaux de gris** ;
   - **Tramage** (Floyd-Steinberg) : simule les teintes intermédiaires par un motif de points ; sans tramage, aplats ;
   - **Assombrir** (0 à 80 %) : garde l'heure et les données, écrites en blanc, lisibles ;
   - **Zoom** et **cadrage** horizontal / vertical : l'image est recadrée en carré 260×260.
3. Dans l'atelier : **Recompiler avec ces réglages**, puis **Installer sur la montre** ; c'est tout.
   Sans l'atelier : **Télécharger fond.png**, le placer dans `resources/drawables/fond.png`, recompiler (`scripts/build.sh`), installer (`scripts/install.sh`), puis sur la montre **Personnaliser › Fond › Image**.

Sans navigateur, le même calcul en ligne de commande (Pillow requis : `python3-pil`). Le configurateur affiche la commande correspondant à ses réglages :

```bash
scripts/convertir-fond.py photo.jpg --assombrir 30                   # 64 couleurs, tramage
scripts/convertir-fond.py photo.jpg --gris --zoom 1.4 --y -0.3       # 4 gris, recadrée
scripts/convertir-fond.py photo.jpg --sans-tramage -o /tmp/essai.png
```

Dans le simulateur Connect IQ, le fond se choisit par **File › Edit Persistent Storage › Edit Application.Properties** (`background` : 0 noir, 1 image).

---

## Intégration continue

`.github/workflows/build.yml` s'exécute à chaque push et pull request sur `main`, et pour chaque tag `v*` :

| Job | Ce qu'il fait |
|---|---|
| **Compile** (`fr255`, `fr255m`) | compile le cadran et publie les `.prg` en artefacts |
| **Tests** (`fr255`, `fr255m`) | compile les tests unitaires et les exécute dans le simulateur, sous Xvfb (Ubuntu 24.04) ; les journaux sont publiés en artefacts |
| **Release** | sur un tag `v*`, seulement si compilation et tests réussissent : crée une release GitHub avec les `.prg` |

L'installation du SDK, des appareils, de leurs polices et de la clé est commune aux deux jobs : `.github/actions/setup-ciq/action.yml`.

### Tests unitaires

Ils sont dans `tests/CadranTests.mc`, annotés `(:test)` : ils ne sont compilés qu'avec `monkeyc --unit-test` et n'alourdissent pas le cadran.

| Test | Vérifie |
|---|---|
| `testCatalogueCoherent` | les tableaux du catalogue (noms, libellés, écrans, emplacements, couleurs, Zambretti) restent alignés |
| `testFormats` | durées, heures, kilomètres, pourcentages, troncature, bornes |
| `testAbreviationsEntrainement` | abréviation de chaque statut d'entraînement, en français et en anglais |
| `testSaisons` | changement de symbole aux dates limites de chaque saison |
| `testReglagesHorsBornes` | un réglage invalide revient à sa valeur par défaut |
| `testToutesLesDonnees` | chacune des données du catalogue se lit sans erreur |
| `testRenduTousLesEcrans` | les 7 écrans se dessinent sans erreur, avec les 3 tailles d'heure et les 2 fonds (noir, image) |
| `testImageDeFond` | l'image de fond intégrée mesure 260×260 |
| `testReglagesAtelier` | les réglages d'`Atelier.mc` existent et ne s'appliquent qu'une fois |

En local, sur une machine où le simulateur démarre :

```bash
scripts/test.sh fr255m      # compile bin/Tests-fr255m.prg, lance le simulateur si besoin, exécute les tests
```

Secrets GitHub nécessaires :

| Secret | Contenu |
|---|---|
| `GARMIN_USERNAME`, `GARMIN_PASSWORD` | compte Garmin, pour télécharger les fichiers d'appareil |
| `GARMIN_AGREEMENT_HASH` | hash d'acceptation de la licence du SDK |
| `GARMIN_DEVELOPER_KEY` | clé de signature en base64 (`base64 -w0 developer_key.der`) ; à défaut, une clé temporaire est générée |

---

## Sécurité

Deux outils limitent la présence de vulnérabilités connues :

| Outil | Workflow | Quand | Ce qu'il fait |
|---|---|---|---|
| **Trivy** | `.github/workflows/securite.yml` | à chaque push et pull request sur `main`, et chaque lundi | analyse le dépôt : vulnérabilités connues, **secrets committés** par erreur, erreurs de configuration. Le rapport complet est publié dans **Security › Code scanning** ; le job **échoue** sur un secret ou une vulnérabilité HAUTE / CRITIQUE corrigeable. |
| **Renovate** | `.github/workflows/renovate.yml` + `renovate.json` | chaque lundi, et immédiatement pour une alerte de sécurité | ouvre des pull requests de mise à jour des actions GitHub et de `connect-iq-sdk-manager-cli` ; elles passent par la compilation et les tests comme tout changement. Une issue **Dependency Dashboard** liste les mises à jour en attente. |

Toutes les actions GitHub sont **épinglées par empreinte de commit** (`@<sha> # vX.Y.Z`) : un tag déplacé ou détourné ne peut pas changer ce qui s'exécute. Renovate tient ces empreintes à jour. Les workflows tournent en **lecture seule** par défaut.

Activer Renovate (une fois) : créer un **jeton « fine-grained »** limité à ce dépôt (*Settings › Developer settings › Personal access tokens*), avec **Contents**, **Pull requests**, **Issues** et **Workflows** en *Read and write*, puis l'enregistrer comme secret `RENOVATE_TOKEN`. Sans lui, le workflow Renovate s'arrête avec un avertissement. Autre possibilité : installer l'[application GitHub Renovate](https://github.com/apps/renovate) sur le dépôt (et supprimer alors `renovate.yml`).

---

## Structure du projet

```
manifest.xml                    application (watchface), appareils, permissions
monkey.jungle                   configuration de compilation
resources/
  drawables/                    icône du lanceur
  properties/properties.xml     réglages par défaut (écran, emplacements, couleurs, saison)
  strings/strings.xml           nom du cadran
source/
  CadranApp.mc                  point d'entrée, menu de réglages
  CadranView.mc                 dessin des écrans, lecture des données, Zambretti, symboles de saison
  Settings.mc                   catalogue des données, menus de réglage, écran Diagnostic
configurateur/index.html        configurateur web autonome
scripts/build.sh                compilation
scripts/install.sh              copie sur la montre (MTP)
scripts/convertir-fond.py       conversion d'une image en fond (palette MIP)
scripts/atelier.py              serveur local : configurateur + recompilation
source/Atelier.mc               réglages issus du configurateur (générés par l'atelier)
scripts/installer-prerequis.sh  installation des prérequis
scripts/test.sh                 tests unitaires dans le simulateur
tests/CadranTests.mc            tests unitaires
.github/actions/setup-ciq/      installation du SDK en CI (action commune)
.github/workflows/build.yml     intégration continue (compilation, tests, release)
.github/workflows/securite.yml  analyse de sécurité Trivy
.github/workflows/renovate.yml  Renovate (mises à jour des dépendances)
renovate.json                   configuration de Renovate
```

## Limites connues

- Certaines données dépendent du firmware et peuvent rester à `--` sur la FR255 : l'écran **Diagnostic** indique ce que la montre fournit réellement.
- Le **score de sommeil** n'est pas fourni aux cadrans par le Forerunner 255 : la case reste à `--`.
- Garmin n'expose pas aux cadrans tiers : statut VFC, charge aiguë, conseils d'entraînement, âge physique, seuil lactique.
- Les tailles des polices « HOT » (écrans Essentiel et Épuré) dépendent de la montre ; l'heure peut frôler les données voisines.
- Sur un écran MIP, la couleur du fond n'influe pas sensiblement sur l'autonomie.
