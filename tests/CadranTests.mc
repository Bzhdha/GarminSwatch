import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Tests unitaires du cadran. Compilés seulement avec `monkeyc --unit-test`,
// exécutés dans le simulateur par `monkeydo <prg> <appareil> -t` (voir scripts/test.sh).

// ---------- catalogue : les tableaux parallèles doivent rester alignés ----------
(:test)
function testCatalogueCoherent(logger as Test.Logger) as Boolean {
    var n = Fields.NAMES.size();
    Test.assertEqualMessage(Fields.LABELS.size(), n, "LABELS et NAMES de tailles différentes");
    Test.assertEqualMessage(Fields.ALL.size(), n, "ALL ne couvre pas toutes les données");
    for (var i = 0; i < Fields.ALL.size(); i++) {
        Test.assertEqualMessage(Fields.ALL[i], i, "ALL[" + i + "] hors séquence");
    }
    for (var i = 0; i < Fields.ARC_OK.size(); i++) {
        Test.assertMessage(Fields.ARC_OK[i] >= 0 && Fields.ARC_OK[i] < n, "ARC_OK contient un identifiant inconnu");
    }
    var l = Fields.LAYOUT_NAMES.size();
    Test.assertEqualMessage(Fields.LAYOUT_SLOTS.size(), l, "LAYOUT_SLOTS et LAYOUT_NAMES de tailles différentes");
    Test.assertEqualMessage(Fields.LAYOUT_SLOT_NAMES.size(), l, "LAYOUT_SLOT_NAMES et LAYOUT_NAMES de tailles différentes");
    for (var i = 0; i < l; i++) {
        Test.assertEqualMessage(Fields.LAYOUT_SLOT_NAMES[i].size(), Fields.LAYOUT_SLOTS[i].size(),
            "écran " + Fields.LAYOUT_NAMES[i] + " : noms et emplacements ne correspondent pas");
        for (var j = 0; j < Fields.LAYOUT_SLOTS[i].size(); j++) {
            var sl = Fields.LAYOUT_SLOTS[i][j];
            Test.assertMessage(sl >= 0 && sl <= 7, "emplacement s" + sl + " inexistant");
        }
    }
    Test.assertEqualMessage(Fields.ACCENT_COLORS.size(), Fields.ACCENT_NAMES.size(), "couleurs et noms de couleurs");
    Test.assertEqualMessage(new CadranView().ZAMBRETTI.size(), 32, "table Zambretti incomplète");
    return true;
}

// ---------- formats ----------
(:test)
function testFormats(logger as Test.Logger) as Boolean {
    var v = new CadranView();
    Test.assertEqual(v.fmt(null), "--");
    Test.assertEqual(v.fmt(42), "42");
    Test.assertEqual(v.dur(null), "--");
    Test.assertEqual(v.dur(3725), "1:02:05");
    Test.assertEqual(v.dur(1505), "25:05");
    Test.assertEqual(v.hhmm(null), "--");
    Test.assertEqual(v.hhmm(27000), "07:30");
    Test.assertEqual(v.km(null), "--");
    Test.assertEqual(v.km(12345), "12.3");
    Test.assertEqual(v.short(null, 4), "--");
    Test.assertEqual(v.short("abcdef", 4), "abcd");
    Test.assertEqual(v.short("ab", 4), "ab");
    Test.assertEqual(v.pct(50, 200), 0.25);
    Test.assertEqual(v.pct(5, 0), 0.0);
    Test.assertEqual(v.pct(null, 100), 0.0);
    Test.assertEqual(v.clamp(0, 1, 9), 1);
    Test.assertEqual(v.clamp(12, 1, 9), 9);
    Test.assertEqual(v.clamp(5, 1, 9), 5);
    return true;
}

// ---------- abréviations du statut d'entraînement ----------
(:test)
function testAbreviationsEntrainement(logger as Test.Logger) as Boolean {
    var v = new CadranView();
    var cas = [
        ["Pic", "PIC"], ["Peaking", "PIC"],
        ["Productif", "PROD"], ["Productive", "PROD"],
        ["Non productif", "NPRO"], ["Unproductive", "NPRO"],
        ["Maintien", "MAIN"], ["Maintaining", "MAIN"],
        ["Récupération", "RÉCU"], ["Recovery", "RÉCU"],
        ["Désentraînement", "DÉSE"], ["Detraining", "DÉSE"],
        ["Surmenage", "SURM"], ["Overreaching", "SURM"],
        ["Tension", "TENS"], ["Strained", "TENS"],
        ["Aucun statut", "--"], ["No Status", "--"],
        ["Inconnu", "Inco"]
    ];
    for (var i = 0; i < cas.size(); i++) {
        Test.assertEqualMessage(v.trainingAbbr(cas[i][0]), cas[i][1], cas[i][0]);
    }
    Test.assertEqual(v.trainingAbbr(null), "--");
    return true;
}

// ---------- saisons ----------
(:test)
function testSaisons(logger as Test.Logger) as Boolean {
    var v = new CadranView();
    // [mois, jour, saison attendue] ; midi UTC pour ne pas changer de jour avec le fuseau
    var cas = [[12, 15, :noel], [1, 6, :noel], [1, 7, :hiver], [3, 19, :hiver], [3, 20, :printemps],
               [6, 21, :ete], [9, 22, :ete], [9, 23, :automne], [11, 30, :automne]];
    for (var i = 0; i < cas.size(); i++) {
        var m = Gregorian.moment({:year => 2026, :month => cas[i][0], :day => cas[i][1], :hour => 12});
        Test.assertEqualMessage(v.season(Gregorian.info(m, Time.FORMAT_SHORT)), cas[i][2],
            cas[i][1] + "/" + cas[i][0]);
    }
    return true;
}

// ---------- réglages : valeurs hors bornes ramenées au défaut ----------
(:test)
function testReglagesHorsBornes(logger as Test.Logger) as Boolean {
    var P = Application.Properties;
    var avant = [P.getValue("s0"), P.getValue("layout"), P.getValue("timeSize"), P.getValue("accent")];

    P.setValue("s0", 999);
    Test.assertEqual(Fields.slot(0), 0);
    P.setValue("layout", -1);
    Test.assertEqual(Fields.layout(), 0);
    P.setValue("timeSize", 7);
    Test.assertEqual(Fields.timeSize(), 0);
    P.setValue("accent", 99);
    Test.assertEqual(Fields.accent(), Fields.ACCENT_COLORS[0]);
    var fond = P.getValue("background");
    P.setValue("background", 5);
    Test.assertEqual(Fields.background(), 0);
    P.setValue("background", fond);

    P.setValue("s0", avant[0]);
    P.setValue("layout", avant[1]);
    P.setValue("timeSize", avant[2]);
    P.setValue("accent", avant[3]);
    return true;
}

// ---------- chaque donnée du catalogue se lit sans erreur ----------
(:test)
function testToutesLesDonnees(logger as Test.Logger) as Boolean {
    var v = new CadranView();
    var am = ActivityMonitor.getInfo();
    var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
    for (var id = 0; id < Fields.NAMES.size(); id++) {
        var d = v.fieldData(id, am, now);
        Test.assertMessage(d.size() >= 3, "donnée " + id + " : résultat incomplet");
        Test.assertMessage(d[1] instanceof String, "donnée " + id + " : valeur non textuelle");
        logger.debug(Fields.NAMES[id] + " = " + d[1]);
    }
    return true;
}

// ---------- chaque écran se dessine sans erreur : tailles d'heure × fonds (noir, image) ----------
(:test)
function testRenduTousLesEcrans(logger as Test.Logger) as Boolean {
    var P = Application.Properties;
    var avant = [P.getValue("layout"), P.getValue("timeSize"), P.getValue("background")];
    // demi-taille pour ménager la mémoire du cadran ; le dessin se met à l'échelle
    var bmp = Graphics.createBufferedBitmap({:width => 130, :height => 130}).get() as Graphics.BufferedBitmap;
    var dc = bmp.getDc();
    var v = new CadranView();
    for (var l = 0; l < Fields.LAYOUT_NAMES.size(); l++) {
        P.setValue("layout", l);
        for (var f = 0; f < Fields.BACKGROUND_NAMES.size(); f++) {
            P.setValue("background", f);
            for (var t = 0; t < Fields.TIME_SIZE_NAMES.size(); t++) {
                P.setValue("timeSize", t);
                v.onUpdate(dc);
            }
        }
        logger.debug("écran " + Fields.LAYOUT_NAMES[l] + " : OK");
    }
    P.setValue("layout", avant[0]);
    P.setValue("timeSize", avant[1]);
    P.setValue("background", avant[2]);
    return true;
}

// ---------- l'image de fond fournie a la taille de l'écran ----------
(:test)
function testImageDeFond(logger as Test.Logger) as Boolean {
    var img = WatchUi.loadResource(Rez.Drawables.Fond);
    Test.assertEqual(img.getWidth(), 260);
    Test.assertEqual(img.getHeight(), 260);
    return true;
}

// ---------- réglages du configurateur (source/Atelier.mc) : clés connues, appliqués une seule fois ----------
(:test)
function testReglagesAtelier(logger as Test.Logger) as Boolean {
    var keys = Atelier.VALUES.keys();
    for (var i = 0; i < keys.size(); i++) {
        Test.assertMessage(Application.Properties.getValue(keys[i] as String) != null, "réglage inconnu : " + keys[i]);
    }
    Fields.applyAtelier();
    Test.assertMessage(!Fields.applyAtelier(), "les réglages ne doivent s'appliquer qu'une fois");
    logger.debug("Atelier : " + keys.size() + " réglage(s), estampille « " + Atelier.STAMP + " »");
    return true;
}
