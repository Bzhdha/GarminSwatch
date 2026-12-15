import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

// Catalogue des données affichables et des réglages du cadran
module Fields {
    // index = identifiant enregistré dans les propriétés s0…s6
    const NAMES = ["Aucune", "Body Battery", "Pas", "Fréq. cardiaque", "Stress", "Batterie montre",
                   "Calories", "Min. intensives", "Étages", "Distance", "Date", "Météo",
                   "Notifications", "Oxymètre", "Respiration", "Altitude", "Récupération",
                   "Score de sommeil", "VO2 max", "Statut entraînement", "Prédiction 5 km", "Prédiction 10 km",
                   "Prédiction semi", "Prédiction marathon", "Lever du soleil", "Coucher du soleil",
                   "Prochain événement", "Pression mer", "Mini / maxi du jour", "Météo demain",
                   "Course semaine", "Vélo semaine", "Dénivelé +", "Dénivelé -", "Étages descendus",
                   "Barre d'inactivité", "Mode nuit", "Tendance pression", "Prévision baro"];
    const LABELS = ["", "BB", "PAS", "FC", "STR", "BAT", "KCAL", "MIN", "ÉTG", "KM", "", "MÉT",
                    "NOT", "SpO2", "RESP", "ALT", "RÉC",
                    "SOM", "VO2", "ENT", "5K", "10K", "SEMI", "MARA", "LEV", "COU",
                    "AGD", "hPa", "", "DEM", "RUN", "VÉLO", "D+", "D-", "DESC",
                    "BOUGE", "NUIT", "BARO", "PRÉV"];
    // données exprimables en pourcentage, seules proposées pour les arcs
    const ARC_OK = [0, 1, 2, 4, 5, 7, 8, 13, 17, 35];
    const ALL = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20,
                 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38];

    // Écrans disponibles. Chaque écran utilise une partie des emplacements s0…s7 :
    // s0 arc gauche, s1 arc droit, s2 haut, s3…s6 cases, s7 arc bas
    const LAYOUT_NAMES = ["Grille + jauges", "Essentiel", "Jauges", "Grille", "Épuré", "Analogique", "Analog. jauge"];
    const LAYOUT_SLOTS = [[0, 1, 2, 3, 4, 5, 6], [2, 5, 6], [0, 1, 2, 5], [3, 4, 5, 6], [5], [2, 3, 4, 5], [7, 2, 5]];
    const LAYOUT_SLOT_NAMES = [
        ["Arc gauche", "Arc droit", "Au-dessus de l'heure", "Grille haut gauche", "Grille haut droite", "Grille bas gauche", "Grille bas droite"],
        ["Haut", "Bas gauche", "Bas droite"],
        ["Arc gauche", "Arc droit", "Haut", "Bas"],
        ["Milieu gauche", "Milieu droite", "Bas gauche", "Bas droite"],
        ["Bas"],
        ["Haut", "Gauche", "Droite", "Bas"],
        ["Arc bas", "Haut", "Bas"]
    ];
    const ARC_SLOTS = [0, 1, 7];

    // ordre figé : l'index est enregistré dans les propriétés accent et gauge (Indigo et Rouge ajoutés à la fin)
    const ACCENT_NAMES = ["Orange", "Ambre", "Jaune", "Vert", "Menthe", "Bleu", "Violet", "Framboise", "Blanc", "Indigo", "Rouge"];
    const ACCENT_COLORS = [0xFF5500, 0xFFAA00, 0xFFFF00, 0x55FF00, 0x00FFAA, 0x00AAFF, 0xAA55FF, 0xFF0055, 0xFFFFFF, 0x5555FF, 0xFF0000];

    function getNum(key, def) {
        var v = Application.Properties.getValue(key);
        return (v instanceof Number) ? v : def;
    }

    function slot(i) {
        var v = getNum("s" + i, 0);
        return (v >= 0 && v < NAMES.size()) ? v : 0;
    }

    function accent() {
        var i = getNum("accent", 0);
        return (i >= 0 && i < ACCENT_COLORS.size()) ? ACCENT_COLORS[i] : ACCENT_COLORS[0];
    }

    function layout() {
        var i = getNum("layout", 0);
        return (i >= 0 && i < LAYOUT_NAMES.size()) ? i : 0;
    }

    function gauge() {
        var i = getNum("gauge", 0);
        return (i >= 0 && i < ACCENT_COLORS.size()) ? ACCENT_COLORS[i] : ACCENT_COLORS[0];
    }

    // taille de l'heure sur l'écran Grille + jauges
    const TIME_SIZE_NAMES = ["Normale", "Grande", "Très grande"];

    function timeSize() {
        var i = getNum("timeSize", 0);
        return (i >= 0 && i < TIME_SIZE_NAMES.size()) ? i : 0;
    }

    // fond : 0 noir, 1 image (resources/drawables/fond.png, préparée avec le configurateur)
    const BACKGROUND_NAMES = ["Noir", "Image"];

    function background() {
        var i = getNum("background", 0);
        return (i >= 0 && i < BACKGROUND_NAMES.size()) ? i : 0;
    }

    // applique une fois les réglages compilés depuis le configurateur (source/Atelier.mc) ;
    // les modifications faites ensuite sur la montre sont conservées
    function applyAtelier() as Boolean {
        if (Atelier.STAMP.equals("")) { return false; }
        var done = Application.Storage.getValue("atelier");
        if (done != null && Atelier.STAMP.equals(done)) { return false; }
        var keys = Atelier.VALUES.keys();
        for (var i = 0; i < keys.size(); i++) {
            Application.Properties.setValue(keys[i] as String, Atelier.VALUES[keys[i]] as Application.PropertyValueType);
        }
        Application.Storage.setValue("atelier", Atelier.STAMP);
        return true;
    }

    function seasonOn() {
        var v = Application.Properties.getValue("season");
        return (v instanceof Boolean) ? v : true;
    }
}

// ---------- menu principal : accessible depuis la liste des cadrans ----------
class SettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => "Grille Jauges"});
        var L = Fields.layout();
        addItem(new WatchUi.MenuItem("Écran", Fields.LAYOUT_NAMES[L], :layout, {}));
        var slots = Fields.LAYOUT_SLOTS[L];
        for (var i = 0; i < slots.size(); i++) {
            addItem(new WatchUi.MenuItem(Fields.LAYOUT_SLOT_NAMES[L][i], Fields.NAMES[Fields.slot(slots[i])], slots[i], {}));
        }
        if (L == 0) {
            addItem(new WatchUi.MenuItem("Taille de l'heure", Fields.TIME_SIZE_NAMES[Fields.timeSize()], :timeSize, {}));
        }
        addItem(new WatchUi.MenuItem("Couleur d'accent", Fields.ACCENT_NAMES[Fields.getNum("accent", 0) % Fields.ACCENT_NAMES.size()], :accent, {}));
        addItem(new WatchUi.MenuItem("Couleur des jauges", Fields.ACCENT_NAMES[Fields.getNum("gauge", 0) % Fields.ACCENT_NAMES.size()], :gauge, {}));
        addItem(new WatchUi.MenuItem("Fond", Fields.BACKGROUND_NAMES[Fields.background()], :background, {}));
        addItem(new WatchUi.ToggleMenuItem("Symbole de saison", null, :season, Fields.seasonOn(), {}));
        addItem(new WatchUi.MenuItem("Diagnostic", "Données fournies par la montre", :diag, {}));
    }
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var id = item.getId();
        if (id == :diag) {
            WatchUi.pushView(new DiagMenu(), new DiagDelegate(), WatchUi.SLIDE_LEFT);
        } else if (id == :season) {
            Application.Properties.setValue("season", (item as WatchUi.ToggleMenuItem).isEnabled());
        } else if (id == :layout) {
            var m = new WatchUi.Menu2({:title => "Écran"});
            for (var i = 0; i < Fields.LAYOUT_NAMES.size(); i++) {
                m.addItem(new WatchUi.MenuItem(Fields.LAYOUT_NAMES[i], null, i, {}));
            }
            m.setFocus(Fields.layout());
            WatchUi.pushView(m, new PickDelegate("layout", item, Fields.LAYOUT_NAMES), WatchUi.SLIDE_LEFT);
        } else if (id == :background) {
            var m = new WatchUi.Menu2({:title => "Fond"});
            for (var i = 0; i < Fields.BACKGROUND_NAMES.size(); i++) {
                m.addItem(new WatchUi.MenuItem(Fields.BACKGROUND_NAMES[i], null, i, {}));
            }
            m.setFocus(Fields.background());
            WatchUi.pushView(m, new PickDelegate("background", item, Fields.BACKGROUND_NAMES), WatchUi.SLIDE_LEFT);
        } else if (id == :timeSize) {
            var m = new WatchUi.Menu2({:title => "Taille de l'heure"});
            for (var i = 0; i < Fields.TIME_SIZE_NAMES.size(); i++) {
                m.addItem(new WatchUi.MenuItem(Fields.TIME_SIZE_NAMES[i], null, i, {}));
            }
            m.setFocus(Fields.timeSize());
            WatchUi.pushView(m, new PickDelegate("timeSize", item, Fields.TIME_SIZE_NAMES), WatchUi.SLIDE_LEFT);
        } else if (id == :accent || id == :gauge) {
            var key = id == :accent ? "accent" : "gauge";
            var m = new WatchUi.Menu2({:title => item.getLabel()});
            for (var i = 0; i < Fields.ACCENT_NAMES.size(); i++) {
                m.addItem(new WatchUi.MenuItem(Fields.ACCENT_NAMES[i], null, i, {}));
            }
            m.setFocus(Fields.getNum(key, 0));
            WatchUi.pushView(m, new PickDelegate(key, item, Fields.ACCENT_NAMES), WatchUi.SLIDE_LEFT);
        } else {
            var list = Fields.ARC_SLOTS.indexOf(id) >= 0 ? Fields.ARC_OK : Fields.ALL;
            var m = new WatchUi.Menu2({:title => item.getLabel()});
            var cur = Fields.slot(id as Number);
            for (var i = 0; i < list.size(); i++) {
                m.addItem(new WatchUi.MenuItem(Fields.NAMES[list[i]], null, list[i], {}));
                if (list[i] == cur) { m.setFocus(i); }
            }
            WatchUi.pushView(m, new PickDelegate("s" + id, item, Fields.NAMES), WatchUi.SLIDE_LEFT);
        }
    }
}

// choix d'une valeur dans une sous-liste : enregistre, met à jour le libellé, revient au menu
class PickDelegate extends WatchUi.Menu2InputDelegate {
    var _key;
    var _parent;
    var _names;

    function initialize(key, parent, names) {
        Menu2InputDelegate.initialize();
        _key = key;
        _parent = parent;
        _names = names;
    }

    function onSelect(item) {
        var v = item.getId() as Number;
        Application.Properties.setValue(_key, v);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        if (_key.equals("layout")) {
            // les emplacements changent avec l'écran : on reconstruit le menu principal
            WatchUi.switchToView(new SettingsMenu(), new SettingsDelegate(), WatchUi.SLIDE_IMMEDIATE);
        } else {
            _parent.setSubLabel(_names[v]);
        }
    }
}

// ---------- diagnostic : toutes les complications exposées par la montre, avec leur valeur ----------
class DiagMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => "Diagnostic"});
        var n = 0;
        if (Toybox has :Complications) {
            var it = Complications.getComplications();
            var c = it.next();
            while (c != null && n < 80) {
                var name = c.longLabel != null ? c.longLabel : (c.shortLabel != null ? c.shortLabel : "type " + c.getType());
                var val = c.value == null ? "(vide)" : c.value.toString();
                if (c.unit != null) { val = val + " " + c.unit; }
                addItem(new WatchUi.MenuItem(name.toString(), val, n, {}));
                n++;
                c = it.next();
            }
        }
        if (n == 0) {
            addItem(new WatchUi.MenuItem("Aucune donnée", "Complications indisponibles", 0, {}));
        }
    }
}

class DiagDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
    }
}
