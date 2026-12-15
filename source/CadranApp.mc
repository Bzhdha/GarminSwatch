import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CadranApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
        Fields.applyAtelier();
    }

    function getInitialView() {
        return [ new CadranView() ];
    }

    // réglages modifiables depuis la montre (liste des cadrans › Grille Jauges Saison › Personnaliser)
    function getSettingsView() {
        return [ new SettingsMenu(), new SettingsDelegate() ];
    }

    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
