# Grille Jauges Saison

*[Version française](README.fr.md)*

Connect IQ watch face for the **Garmin Forerunner 255 Music** (and Forerunner 255), configurable directly on the watch:
7 screens, 38 selectable data fields, accent and gauge colours, a small seasonal symbol, and a barometric forecast.

The repository also includes a web **configurator** (`configurateur/index.html`): settings preview, turning an image into a watch face background and, when started through `scripts/atelier.py`, rebuilding the watch face with those settings.

> This repository previously held the "Swatch" watch face. Its code is still available in the Git history (commit `e7ae25a` and earlier).

The watch face itself is in French (data labels, settings menus).

---

## Features

### Screens

| Screen | Configurable slots |
|---|---|
| **Grille + jauges** (grid + gauges, default) | left arc, right arc, above the time, 4 cells |
| Essentiel (essential) | top, bottom left, bottom right |
| Jauges (gauges) | left arc, right arc, top, bottom |
| Grille (grid) | 4 cells |
| Épuré (minimal) | bottom |
| Analogique (analog) | top, left, right, bottom |
| Analog. jauge (analog + gauge) | bottom arc, top, bottom |

Every screen shows a **4-segment battery icon** at the top (one segment per 25 %, red below 15 %).

Slots are shared between screens: the field chosen for "bottom left" on Grille + jauges is also the "bottom" field on Jauges and Épuré.

### Available data

| Category | Fields |
|---|---|
| Health | Body Battery, heart rate, stress, pulse ox (SpO₂), respiration, sleep score |
| Today's activity | steps, calories, intensity minutes, floors climbed / descended, distance, ascent / descent, move bar |
| Training | recovery time, VO2 max, training status, 5 km / 10 km / half / marathon race predictions, weekly run and bike distance |
| Environment | current weather, tomorrow's weather, today's high / low, sunrise / sunset, altitude, sea-level pressure, 3-hour pressure trend, **barometric forecast** |
| Other | date, notifications, next calendar event, sleep mode, watch battery |

Arcs only accept fields that can be shown as a percentage: Body Battery, steps (goal), stress, battery, intensity minutes (weekly goal), floors (goal), pulse ox, sleep score, move bar.

### Barometric forecast

**Zambretti** method: the 3-hour pressure trend (corrected for elevation change, about 0.12 hPa per metre), the sea-level pressure and the season give a short outlook: Beau (fair), Nuageux (cloudy), Variable (changeable), Mieux (improving), Se gâte (worsening), Averses (showers), Pluie (rain), Tempête (stormy).

- Shows `--` during a timed activity, with less than 2 hours of history, or when elevation changed by more than 150 m over 3 hours.
- **Storm alert**: the text turns red when pressure drops by more than 4 hPa in 3 hours.
- A local outlook for roughly the next 12 hours, useful without a phone; it is not a substitute for a real weather forecast.

### Seasonal symbol

Plain black background (stronger colours) with a small drawing at the bottom, chosen by date:

| Period | Symbol |
|---|---|
| 1 December – 6 January | Christmas tree |
| 7 January – 19 March | skier |
| 20 March – 20 June | bunch of flowers |
| 21 June – 22 September | sun |
| 23 September – 30 November | tree losing its leaves |

Can be turned off in the settings. Not drawn on the Analog. jauge screen (the gauge uses the bottom of the screen).

### Settings on the watch

Hold **UP (MENU)** › **Watch Face** › **Grille Jauges Saison** › **Customize**:

- **Écran** (screen): choose one of the 7 layouts (the menu is rebuilt with the slots of the chosen screen);
- one entry per **slot**;
- **Taille de l'heure** (time size, *Grille + jauges* screen only): Normale, Grande or Très grande;
- **Couleur d'accent** (accent colour: labels, centre of the hands) and **Couleur des jauges** (gauge colour: arcs, battery): 11 colours from the MIP display palette;
- **Fond** (background): Noir (black) or Image (the `resources/drawables/fond.png` image built into the watch face, see "Background image");
- **Symbole de saison** (seasonal symbol): on / off;
- **Diagnostic**: lists every data source the watch exposes to watch faces, with its current value.

Settings are stored on the watch. A sideloaded watch face (not from the Connect IQ Store) cannot be configured from the Garmin Connect app.

---

## Using the watch face yourself

No Garmin key or authorisation is needed: a sideloaded watch face is signed with an RSA key that anyone generates on their own machine. Depending on what you want:

| I want to… | I need | How |
|---|---|---|
| **install the watch face as is** | nothing | download your watch's `.prg` from the [releases](https://github.com/Bzhdha/GarminSwatch/releases), copy it to `GARMIN/Apps`, unplug the watch |
| **try settings, convert an image** | a browser | open `configurateur/index.html` |
| **my own background, my settings, rebuild** | Linux, a free Garmin account | `scripts/installer-prerequis.sh`, then `scripts/atelier.py` |
| **build with my fork's CI** | GitHub secrets in the fork | see "Continuous integration" |

To rebuild:

- **The signing key** `developer_key.der` is created automatically by `scripts/build.sh` (and so by the atelier) on first run. It is not registered anywhere at Garmin.
- **Keep the same key** for all your versions: the watch then recognises the update and keeps its settings. Back it up, never publish it.
- **The Garmin account** is only used to download the watch definitions in the SDK Manager; the SDK itself downloads without an account.
- **Fork with CI**: set `GARMIN_USERNAME`, `GARMIN_PASSWORD`, `GARMIN_AGREEMENT_HASH` and `GARMIN_DEVELOPER_KEY` (your own key, base64-encoded). Without `GARMIN_DEVELOPER_KEY`, each build is signed with a different temporary key: avoid this for a watch face you update.
- **Publishing on the Connect IQ Store**: requires a Garmin developer account and a new application id (`id` in `manifest.xml`); this one belongs to this watch face. Not needed for sideloading.

---

## Requirements

Ubuntu 24.04 or later. One script installs and checks everything; it only asks for `sudo` when packages are missing:

```bash
scripts/installer-prerequis.sh
```

| Item | Purpose | How the script gets it |
|---|---|---|
| Java 17 or later | `monkeyc` compiler | `openjdk-21-jre-headless` package if no Java is installed |
| `openssl`, `curl`, `unzip`, `python3` | signing key, downloads | packages |
| WebKitGTK 4.1, libsoup 3, libsecret, libusb | SDK Manager and simulator | packages |
| gvfs MTP (`gio`) | copying to the watch | `gvfs-backends`, `libmtp-runtime` packages |
| Connect IQ SDK (latest, 9.3.1 tested) | compiler, simulator | downloaded from Garmin's public list, **no account** |
| `fr255`, `fr255m` definitions and their fonts | screen, fonts and API of each watch | the script opens the **SDK Manager** ([developer.garmin.com/connect-iq/sdk](https://developer.garmin.com/connect-iq/sdk/)): sign in with a free **Garmin account**, **Devices** tab |
| Pillow (optional) | `scripts/convertir-fond.py` | `sudo apt install python3-pil` |

The SDK 9.3.1 simulator starts directly on Ubuntu 24.04 and 26.04; the 9.3.0 one required `libwebkit2gtk-4.0`, which these versions no longer ship.

The signing key is created by `scripts/build.sh` on first run (see "Using the watch face yourself"). `developer_key.der` is **private** and excluded from the repository (`.gitignore`).

---

## Build and install

```bash
scripts/build.sh            # builds for fr255m → bin/GrilleJauges-fr255m.prg
scripts/build.sh fr255      # Forerunner 255 (non-Music) variant
scripts/install.sh          # copies to the watch connected over USB
```

Then **unplug the watch**: it installs the watch face when it leaves USB mode. Select it under **Watch Face**.

Without the scripts:

```bash
monkeyc -d fr255m -f monkey.jungle -y developer_key.der -o bin/GrilleJauges-fr255m.prg
gio copy bin/GrilleJauges-fr255m.prg "/run/user/$(id -u)/gvfs/mtp:host=091e_<id>/Internal Storage/GARMIN/Apps/GrilleJauges.prg"
```

**Uninstall**: delete `GARMIN/Apps/GrilleJauges.prg` with the watch connected, or remove the face from the **Watch Face** menu.

**If it crashes** ("IQ!" screen on the watch): the log is in `GARMIN/Apps/LOGS/` (`CIQ_LOG.YML` / `.BAK`).

Prebuilt `.prg` files are attached to each [GitHub release](../../releases).

---

## Web configurator

Two ways to open it:

| | Command | What it can do |
|---|---|---|
| **Preview only** | open `configurateur/index.html` in a browser | settings, preview, image conversion, summary |
| **Atelier** (workshop) | `scripts/atelier.py`, then http://127.0.0.1:8255/ | the whole preview, plus **Recompiler avec ces réglages** (rebuild with these settings), install to the watch and open in the simulator |

- round 260×260 px preview showing the current time;
- the 7 screens, data per slot, accent colour, black / white / seasonal / image background, 12 h / 24 h;
- converting an image into a watch face background (see below);
- a summary to copy.

Opened on its own, it is a **preview** tool: it does not change the watch. Fonts and values are examples, so the real rendering may differ slightly. It offers all 38 of the watch face's fields, with the same labels as on the watch. The page is in French.

### Rebuilding from the atelier

`scripts/atelier.py` serves the configurator and builds on request (Python 3, standard library, listens on 127.0.0.1 only). Once the settings look right, the **Compiler le cadran** (build the watch face) section:

1. turns the preview into watch settings: screen, field for each slot, accent colour (also used for gauges), time size, background (black, season, image);
2. if an image was chosen, writes `resources/drawables/fond.png` (the previous one is kept in `bin/fond-precedent.png`);
3. generates `source/Atelier.mc`, holding these settings and a stamp;
4. runs `scripts/build.sh` for the ticked watches, shows the log and offers the `.prg` files;
5. offers **Installer sur la montre** (install to the watch, `scripts/install.sh`, watch connected over USB) and, if the Connect IQ simulator starts on the machine (SDK 9.3.1 or later), **Simulateur**.

A watch **keeps its settings** when a watch face is reinstalled, so new default values would not be enough. On start-up the watch face compares the stamp in `Atelier.mc` with the one it stored and applies the settings **only once**. They can then be changed on the watch as usual.

Not carried over to the watch: the white background (it shows black), a forced season theme (it follows the date), 12 h / 24 h (system setting). The page says so before building.

`source/Atelier.mc` and `fond.png` are repository files: `git status` shows what the atelier changed; commit them to keep them, or `git checkout -- source/Atelier.mc resources/drawables/fond.png` to go back.

### Background image

The Forerunner 255 MIP display shows only **64 colours** (each red, green, blue channel is 00, 55, AA or FF), including **4 greys**. A photo must therefore be converted before it can be used as a background.

Garmin does not let you send an image to a sideloaded watch face: the image is **built into the watch face at compile time**. A default one (night sky) is provided.

1. In the configurator, **Fond › Image** (background › image), then **Choisir une image…** (choose an image).
2. Adjust the conversion; the preview shows the exact result, pixel for pixel:
   - **64 couleurs** (64 colours) or **4 niveaux de gris** (4 greys);
   - **Tramage** (Floyd-Steinberg dithering): simulates in-between shades with a dot pattern; without it, flat areas;
   - **Assombrir** (darken, 0 to 80 %): keeps the time and fields, drawn in white, readable;
   - **Zoom** and horizontal / vertical **cadrage** (framing): the image is cropped to a 260×260 square.
3. In the atelier: **Recompiler avec ces réglages**, then **Installer sur la montre**; that's all.
   Without the atelier: **Télécharger fond.png** (download), put it in `resources/drawables/fond.png`, rebuild (`scripts/build.sh`), install (`scripts/install.sh`), then on the watch **Customize › Fond › Image**.

Without a browser, the same conversion from the command line (requires Pillow: `python3-pil`). The configurator shows the command matching its settings:

```bash
scripts/convertir-fond.py photo.jpg --assombrir 30                   # 64 colours, dithering
scripts/convertir-fond.py photo.jpg --gris --zoom 1.4 --y -0.3       # 4 greys, reframed
scripts/convertir-fond.py photo.jpg --sans-tramage -o /tmp/test.png
```

In the Connect IQ simulator, pick the background with **File › Edit Persistent Storage › Edit Application.Properties** (`background`: 0 black, 1 image).

---

## Continuous integration

`.github/workflows/build.yml` runs on every push and pull request to `main`, and on every `v*` tag:

| Job | What it does |
|---|---|
| **Compile** (`fr255`, `fr255m`) | builds the watch face and uploads the `.prg` files as artifacts |
| **Tests** (`fr255`, `fr255m`) | builds the unit tests and runs them in the simulator under Xvfb (Ubuntu 24.04); logs are uploaded as artifacts |
| **Release** | on a `v*` tag, only if build and tests succeed: creates a GitHub release with the `.prg` files |

Installing the SDK, devices, their fonts and the signing key is shared by both jobs: `.github/actions/setup-ciq/action.yml`.

### Unit tests

They live in `tests/CadranTests.mc` and are annotated `(:test)`: they are only compiled with `monkeyc --unit-test` and add nothing to the watch face.

| Test | Checks |
|---|---|
| `testCatalogueCoherent` | catalogue arrays (names, labels, screens, slots, colours, Zambretti) stay aligned |
| `testFormats` | durations, times, kilometres, percentages, truncation, bounds |
| `testAbreviationsEntrainement` | abbreviation of each training status, in French and English |
| `testSaisons` | seasonal symbol changes on each season's boundary dates |
| `testReglagesHorsBornes` | an invalid setting falls back to its default |
| `testToutesLesDonnees` | every field in the catalogue reads without error |
| `testRenduTousLesEcrans` | all 7 screens draw without error, with the 3 time sizes and both backgrounds (black, image) |
| `testImageDeFond` | the built-in background image is 260×260 |
| `testReglagesAtelier` | settings in `Atelier.mc` exist and are applied only once |

Locally, on a machine where the simulator starts:

```bash
scripts/test.sh fr255m      # builds bin/Tests-fr255m.prg, starts the simulator if needed, runs the tests
```

Required GitHub secrets:

| Secret | Content |
|---|---|
| `GARMIN_USERNAME`, `GARMIN_PASSWORD` | Garmin account, to download device files |
| `GARMIN_AGREEMENT_HASH` | SDK licence agreement hash |
| `GARMIN_DEVELOPER_KEY` | signing key in base64 (`base64 -w0 developer_key.der`); if missing, a temporary key is generated |

---

## Security

Two tools keep known vulnerabilities out of the repository:

| Tool | Workflow | When | What it does |
|---|---|---|---|
| **Trivy** | `.github/workflows/securite.yml` | every push and pull request to `main`, and every Monday | scans the repository for known vulnerabilities, **committed secrets** and configuration mistakes. The full report goes to **Security › Code scanning**; the job **fails** on a secret or a fixable HIGH / CRITICAL vulnerability. |
| **Renovate** | `.github/workflows/renovate.yml` + `renovate.json` | every Monday, and right away for a security alert | opens pull requests to update GitHub Actions and `connect-iq-sdk-manager-cli`; these updates go through the build and tests like any other change. A **Dependency Dashboard** issue lists pending updates. |

All GitHub Actions are **pinned by commit digest** (`@<sha> # vX.Y.Z`): a moved or hijacked tag cannot change what runs. Renovate keeps the digests up to date. Workflows run with **read-only** permissions by default.

Enabling Renovate (once): create a **fine-grained token** limited to this repository (*Settings › Developer settings › Personal access tokens*), with **Contents**, **Pull requests**, **Issues** and **Workflows** set to *Read and write*, then save it as the `RENOVATE_TOKEN` secret. Until then the Renovate workflow stops with a warning. Alternative: install the [Renovate GitHub App](https://github.com/apps/renovate) on the repository (then remove `renovate.yml`).

---

## Project structure

```
manifest.xml                    application (watch face), devices, permissions
monkey.jungle                   build configuration
resources/
  drawables/                    launcher icon
  properties/properties.xml     default settings (screen, slots, colours, season)
  strings/strings.xml           watch face name
source/
  CadranApp.mc                  entry point, settings menu
  CadranView.mc                 screen drawing, data reading, Zambretti, seasonal symbols
  Settings.mc                   data catalogue, settings menus, Diagnostic screen
configurateur/index.html        standalone web configurator
scripts/build.sh                build
scripts/install.sh              copy to the watch (MTP)
scripts/convertir-fond.py       convert an image into a background (MIP palette)
scripts/atelier.py              local server: configurator + rebuild
source/Atelier.mc               settings from the configurator (generated by the atelier)
scripts/installer-prerequis.sh  requirements setup
scripts/test.sh                 unit tests in the simulator
tests/CadranTests.mc            unit tests
.github/actions/setup-ciq/      SDK setup in CI (shared action)
.github/workflows/build.yml     continuous integration (build, tests, release)
.github/workflows/securite.yml  Trivy security scan
.github/workflows/renovate.yml  Renovate (dependency updates)
renovate.json                   Renovate configuration
```

## Known limitations

- Some fields depend on the firmware and may stay at `--` on the FR255: the **Diagnostic** screen shows what the watch actually provides.
- The **sleep score** is not provided to watch faces by the Forerunner 255: the field stays at `--`.
- Garmin does not expose to third-party watch faces: HRV status, acute load, training suggestions, fitness age, lactate threshold.
- The size of the "HOT" number fonts (Essentiel and Épuré screens) depends on the watch; the time may come close to neighbouring fields.
- On a MIP display, the background colour has no noticeable effect on battery life.
