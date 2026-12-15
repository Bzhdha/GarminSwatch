import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

// Cadran « Grille + jauges » avec date au-dessus de l'heure et fond saisonnier.
// Coordonnées pensées pour un écran rond 260×260 (Forerunner 255 Music), mises à l'échelle sinon.
class CadranView extends WatchUi.WatchFace {

    const WHITE = 0xFFFFFF;
    const DIM = 0xAAAAAA;
    const TRACK = 0x555555;
    const JOURS = ["DIM", "LUN", "MAR", "MER", "JEU", "VEN", "SAM"];

    var _sc = 1.0;
    var _accent = 0xFF5500;
    var _gauge = 0xFF5500;
    var _seed = 1;
    var _fond = null;   // image de fond, chargée seulement quand le réglage Fond = Image

    function initialize() {
        WatchFace.initialize();
    }

    // ---------- utilitaires ----------
    function s(v) {
        return (v * _sc).toNumber();
    }

    function rnd() {
        _seed = ((_seed.toLong() * 16807l) % 2147483647l).toNumber();
        return _seed.toFloat() / 2147483647.0;
    }

    // angle « horloge » : 0 en haut, sens horaire
    function px(cx, cy, r, deg) {
        var a = (deg - 90) * Math.PI / 180.0;
        return [cx + r * Math.cos(a), cy + r * Math.sin(a)];
    }

    function season(info) {
        var k = info.month * 100 + info.day;
        if (k >= 1201 || k <= 106) { return :noel; }
        if (k < 320) { return :hiver; }
        if (k < 621) { return :printemps; }
        if (k < 923) { return :ete; }
        return :automne;
    }

    // ---------- données ----------
    // valeur d'une complication système (API 4.2+), source la plus fiable sur FR255
    function compValue(type) {
        if (Toybox has :Complications) {
            try {
                var c = Complications.getComplication(new Complications.Id(type));
                if (c != null && c.value != null) { return c.value.toNumber(); }
            } catch (e) {
            }
        }
        return null;
    }

    // premier échantillon non vide d'un historique, du plus récent au plus ancien
    function firstSample(it) {
        if (it == null) { return null; }
        var smp = it.next();
        var n = 0;
        while (smp != null && n < 30) {
            if (smp.data != null) { return smp.data.toNumber(); }
            smp = it.next();
            n++;
        }
        return null;
    }

    function bodyBattery() {
        var v = compValue(Complications.COMPLICATION_TYPE_BODY_BATTERY);
        if (v != null) { return v; }
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            return firstSample(SensorHistory.getBodyBatteryHistory({:period => 30, :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    function stress() {
        var v = compValue(Complications.COMPLICATION_TYPE_STRESS);
        if (v != null) { return v; }
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            return firstSample(SensorHistory.getStressHistory({:period => 30, :order => SensorHistory.ORDER_NEWEST_FIRST}));
        }
        return null;
    }

    function heartRate() {
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentHeartRate != null) { return ai.currentHeartRate; }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            var smp = it.next();
            if (smp != null && smp.heartRate != null && smp.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                return smp.heartRate;
            }
        }
        return null;
    }

    function temperature() {
        if ((Toybox has :Weather) && (Weather has :getCurrentConditions)) {
            var c = Weather.getCurrentConditions();
            if (c != null && c.temperature != null) { return c.temperature.toNumber(); }
        }
        return null;
    }

    function fmt(v) {
        return v == null ? "--" : v.toString();
    }

    function pct(v, goal) {
        if (v == null || goal == null || goal <= 0) { return 0.0; }
        return v.toFloat() / goal;
    }

    // [libellé, valeur affichée, remplissage 0..1] pour une donnée du catalogue Fields
    function fieldData(id, am, now) {
        var lbl = Fields.LABELS[id];
        if (id == 1) { var v = bodyBattery(); return [lbl, fmt(v), pct(v, 100)]; }
        if (id == 2) { return [lbl, fmt(am.steps), pct(am.steps, am.stepGoal)]; }
        if (id == 3) { return [lbl, fmt(heartRate()), 0.0]; }
        if (id == 4) { var v = stress(); return [lbl, fmt(v), pct(v, 100)]; }
        if (id == 5) { var b = System.getSystemStats().battery.toNumber(); return [lbl, b + "%", pct(b, 100)]; }
        if (id == 6) { return [lbl, fmt(am.calories), 0.0]; }
        if (id == 7) {
            var m = (am has :activeMinutesWeek && am.activeMinutesWeek != null) ? am.activeMinutesWeek.total : null;
            var g = (am has :activeMinutesWeekGoal) ? am.activeMinutesWeekGoal : null;
            return [lbl, fmt(m), pct(m, g)];
        }
        if (id == 8) {
            var f = (am has :floorsClimbed) ? am.floorsClimbed : null;
            var g = (am has :floorsClimbedGoal) ? am.floorsClimbedGoal : null;
            return [lbl, fmt(f), pct(f, g)];
        }
        if (id == 9) { return [lbl, am.distance == null ? "--" : (am.distance / 100000.0).format("%.1f"), 0.0]; }
        if (id == 10) { return [lbl, JOURS[now.day_of_week - 1] + " " + now.day, 0.0]; }
        if (id == 11) { var t = temperature(); return [lbl, t == null ? "--" : t + "°", 0.0]; }
        if (id == 12) { return [lbl, fmt(System.getDeviceSettings().notificationCount), 0.0]; }
        if (id == 13) { var o = compValue(Complications.COMPLICATION_TYPE_PULSE_OX); return [lbl, o == null ? "--" : o + "%", pct(o, 100)]; }
        if (id == 14) { return [lbl, fmt((am has :respirationRate) ? am.respirationRate : null), 0.0]; }
        if (id == 15) { return [lbl, fmt(compValue(Complications.COMPLICATION_TYPE_ALTITUDE)), 0.0]; }
        if (id == 16) {
            // temps de récupération : minutes via la complication, sinon heures via ActivityMonitor
            var mn = compValue(Complications.COMPLICATION_TYPE_RECOVERY_TIME);
            var h = mn != null ? ((mn + 59) / 60) : ((am has :timeToRecovery) ? am.timeToRecovery : null);
            return [lbl, h == null ? "--" : h + "h", 0.0];
        }
        if (id == 17) {
            // absent du FR255 : sans ce test, l'accès au symbole fait planter le cadran
            var v = (Complications has :COMPLICATION_TYPE_SLEEP_SCORE) ? compValue(Complications.COMPLICATION_TYPE_SLEEP_SCORE) : null;
            return [lbl, fmt(v), pct(v, 100)];
        }
        if (id == 18) { return [lbl, fmt(compValue(Complications.COMPLICATION_TYPE_VO2MAX_RUN)), 0.0]; }
        if (id == 19) { return [lbl, trainingAbbr(compRaw(Complications.COMPLICATION_TYPE_TRAINING_STATUS)), 0.0]; }
        if (id == 20) { return [lbl, dur(compValue(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_5K)), 0.0]; }
        if (id == 21) { return [lbl, dur(compValue(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_10K)), 0.0]; }
        if (id == 22) { return [lbl, dur(compValue(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_HALF_MARATHON)), 0.0]; }
        if (id == 23) { return [lbl, dur(compValue(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_MARATHON)), 0.0]; }
        if (id == 24) { return [lbl, hhmm(compValue(Complications.COMPLICATION_TYPE_SUNRISE)), 0.0]; }
        if (id == 25) { return [lbl, hhmm(compValue(Complications.COMPLICATION_TYPE_SUNSET)), 0.0]; }
        if (id == 26) { return [lbl, short(compRaw(Complications.COMPLICATION_TYPE_CALENDAR_EVENTS), 8), 0.0]; }
        if (id == 27) {
            var pa = compRaw(Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE);
            return [lbl, pa == null ? "--" : (pa.toFloat() / 100.0).toNumber().toString(), 0.0];
        }
        if (id == 28) { return [lbl, short(compRaw(Complications.COMPLICATION_TYPE_HIGH_LOW_TEMPERATURE), 10), 0.0]; }
        if (id == 29) { return [lbl, tomorrow(), 0.0]; }
        if (id == 30) { return [lbl, km(compRaw(Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE)), 0.0]; }
        if (id == 31) { return [lbl, km(compRaw(Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE)), 0.0]; }
        if (id == 32) { return [lbl, (am has :metersClimbed && am.metersClimbed != null) ? am.metersClimbed.toNumber() + "m" : "--", 0.0]; }
        if (id == 33) { return [lbl, (am has :metersDescended && am.metersDescended != null) ? am.metersDescended.toNumber() + "m" : "--", 0.0]; }
        if (id == 34) { return [lbl, fmt((am has :floorsDescended) ? am.floorsDescended : null), 0.0]; }
        if (id == 35) {
            var mv = (am has :moveBarLevel) ? am.moveBarLevel : null;
            return [lbl, mv == null ? "--" : mv + "/5", pct(mv, 5)];
        }
        if (id == 36) {
            var sl = (am has :isSleepMode) ? am.isSleepMode : null;
            return [lbl, sl == null ? "--" : (sl ? "oui" : "non"), 0.0];
        }
        if (id == 37) { return [lbl, pressureTrend(), 0.0]; }
        if (id == 38) { return baroForecast(lbl, now); }
        return ["", "", 0.0];
    }

    // ---------- formats ----------
    function compRaw(type) {
        if (Toybox has :Complications) {
            try {
                var c = Complications.getComplication(new Complications.Id(type));
                if (c != null) { return c.value; }
            } catch (e) {
            }
        }
        return null;
    }

    function short(v, n) {
        if (v == null) { return "--"; }
        var t = v.toString();
        return t.length() > n ? t.substring(0, n) : t;
    }

    // statut d'entraînement → abréviation de 4 caractères au plus (libellés français ou anglais)
    const TRAINING_KEYS = [["aucun", "--"], ["pas de", "--"], ["no status", "--"], ["none", "--"],
                           ["non prod", "NPRO"], ["unprod", "NPRO"],
                           ["productif", "PROD"], ["productive", "PROD"],
                           ["maint", "MAIN"],
                           ["cup", "RÉCU"], ["recover", "RÉCU"],
                           ["sentra", "DÉSE"], ["detrain", "DÉSE"],
                           ["surmen", "SURM"], ["overreach", "SURM"],
                           ["tension", "TENS"], ["strain", "TENS"],
                           ["pic", "PIC"], ["peak", "PIC"]];

    function trainingAbbr(v) {
        if (v == null) { return "--"; }
        var t = v.toString().toLower();
        for (var i = 0; i < TRAINING_KEYS.size(); i++) {
            if (t.find(TRAINING_KEYS[i][0]) != null) { return TRAINING_KEYS[i][1]; }
        }
        return short(v, 4);
    }

    // secondes → h:mm:ss ou m:ss
    function dur(sec) {
        if (sec == null) { return "--"; }
        var h = sec / 3600;
        var m = (sec % 3600) / 60;
        var x = sec % 60;
        return h > 0 ? h + ":" + m.format("%02d") + ":" + x.format("%02d") : m + ":" + x.format("%02d");
    }

    // secondes depuis minuit → HH:MM
    function hhmm(sec) {
        if (sec == null) { return "--"; }
        return (sec / 3600).format("%02d") + ":" + ((sec % 3600) / 60).format("%02d");
    }

    function km(m) {
        if (m == null) { return "--"; }
        return (m.toFloat() / 1000.0).format("%.1f");
    }

    // prévision de demain : maxi / mini
    function tomorrow() {
        if ((Toybox has :Weather) && (Weather has :getDailyForecast)) {
            var f = Weather.getDailyForecast();
            if (f != null && f.size() > 1 && f[1] != null) {
                var hi = f[1].highTemperature;
                var lo = f[1].lowTemperature;
                if (hi != null && lo != null) { return hi.toNumber() + "/" + lo.toNumber() + "°"; }
            }
        }
        return "--";
    }

    // ---------- prévision barométrique (méthode Zambretti) ----------
    // Libellés courts par numéro Zambretti : 1-9 en baisse, 10-19 stable, 20-32 en hausse.
    const ZAMBRETTI = ["Beau", "Beau", "Se gâte", "Averses", "Averses", "Pluie", "Pluie", "Pluie", "Tempête",
                       "Beau", "Beau", "Nuageux", "Averses", "Averses", "Variable", "Pluie", "Pluie", "Pluie", "Tempête",
                       "Beau", "Beau", "Mieux", "Mieux", "Nuageux", "Averses", "Variable", "Mieux", "Mieux",
                       "Variable", "Pluie", "Tempête", "Tempête"];

    // [plus récent, plus ancien, écart en secondes] d'un historique de capteur
    function span(it) {
        if (it == null) { return null; }
        var newest = null;
        var oldest = null;
        var smp = it.next();
        while (smp != null) {
            if (smp.data != null && smp.when != null) {
                if (newest == null) { newest = smp; }
                oldest = smp;
            }
            smp = it.next();
        }
        if (newest == null || oldest == null) { return null; }
        return [newest.data, oldest.data, newest.when.value() - oldest.when.value()];
    }

    function baroForecast(lbl, now) {
        // pendant une activité, le dénivelé fausse la tendance : on se tait
        var ai = Activity.getActivityInfo();
        if (ai != null && (ai has :timerState) && ai.timerState == Activity.TIMER_STATE_ON) { return [lbl, "--", 0.0]; }
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getPressureHistory)) { return [lbl, "--", 0.0]; }

        var opt = {:period => new Time.Duration(3 * 3600), :order => SensorHistory.ORDER_NEWEST_FIRST};
        var pr = span(SensorHistory.getPressureHistory(opt));
        if (pr == null || pr[2] < 7200) { return [lbl, "--", 0.0]; }   // il faut au moins 2 h d'historique

        // tendance ramenée à 3 h, en hPa, corrigée du dénivelé (≈ 0,12 hPa par mètre)
        var dp = (pr[0] - pr[1]) / 100.0 * (10800.0 / pr[2]);
        if (SensorHistory has :getElevationHistory) {
            var el = span(SensorHistory.getElevationHistory(opt));
            if (el != null) {
                var dz = el[0] - el[1];
                if (dz > 150 || dz < -150) { return [lbl, "--", 0.0]; }
                dp = dp + 0.12 * dz;
            }
        }

        // pression au niveau de la mer, en hPa
        var slp = compRaw(Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE);
        if (slp == null && ai != null && (ai has :meanSeaLevelPressure)) { slp = ai.meanSeaLevelPressure; }
        if (slp == null) { return [lbl, "--", 0.0]; }
        var p = slp.toFloat() / 100.0;

        var z;
        var summer = now.month >= 4 && now.month <= 9;
        if (dp <= -1.6) {
            z = (127 - 0.12 * p).toNumber();
            if (summer) { z = z - 1; }
            z = clamp(z, 1, 9);
        } else if (dp >= 1.6) {
            z = (185 - 0.16 * p).toNumber();
            if (summer) { z = z + 1; }
            z = clamp(z, 20, 32);
        } else {
            z = clamp((144 - 0.13 * p).toNumber(), 10, 19);
        }
        var txt = ZAMBRETTI[z - 1];
        // alerte orage : chute rapide
        if (dp <= -4.0) { return [lbl, txt, 0.0, 0xFF0000]; }
        return [lbl, txt, 0.0];
    }

    function clamp(v, lo, hi) {
        return v < lo ? lo : (v > hi ? hi : v);
    }

    // variation de la pression sur environ 3 h, en hPa
    function pressureTrend() {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getPressureHistory)) {
            var it = SensorHistory.getPressureHistory({:period => new Time.Duration(3 * 3600), :order => SensorHistory.ORDER_NEWEST_FIRST});
            if (it != null) {
                var newest = null;
                var oldest = null;
                var smp = it.next();
                while (smp != null) {
                    if (smp.data != null) {
                        if (newest == null) { newest = smp.data; }
                        oldest = smp.data;
                    }
                    smp = it.next();
                }
                if (newest != null && oldest != null) {
                    var d = (newest - oldest) / 100.0;
                    return (d >= 0 ? "+" : "") + d.format("%.1f");
                }
            }
        }
        return "--";
    }

    // ---------- dessin ----------
    function onUpdate(dc as Graphics.Dc) as Void {
        _sc = dc.getWidth() / 260.0;
        _accent = Fields.accent();
        _gauge = Fields.gauge();
        var L = Fields.layout();
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var am = ActivityMonitor.getInfo();

        dc.setColor(0x000000, 0x000000);
        dc.clear();
        drawBackground(dc);
        // l'écran Analog. jauge a sa jauge en bas, là où se dessine le symbole
        if (Fields.seasonOn() && L != 6) { drawSeason(dc, season(now)); }

        if (L == 5 || L == 6) { drawTicks(dc, L == 6); }
        drawBattery(dc);

        if (L == 0) {          // Grille + jauges
            arcSlot(dc, 0, :left, am, now);
            arcSlot(dc, 1, :right, am, now);
            lineSlot(dc, 2, 64, am, now);
            var ts = Fields.timeSize();
            drawTime(dc, 110, ts == 2 ? Graphics.FONT_NUMBER_THAI_HOT : (ts == 1 ? Graphics.FONT_NUMBER_HOT : Graphics.FONT_NUMBER_MEDIUM));
            fieldSlot(dc, 3, 92, 162, am, now);
            fieldSlot(dc, 4, 168, 162, am, now);
            fieldSlot(dc, 5, 92, 208, am, now);
            fieldSlot(dc, 6, 168, 208, am, now);
        } else if (L == 1) {   // Essentiel
            fieldSlot(dc, 2, 130, 70, am, now);
            drawTime(dc, 138, Graphics.FONT_NUMBER_HOT);
            fieldSlot(dc, 5, 84, 200, am, now);
            fieldSlot(dc, 6, 176, 200, am, now);
        } else if (L == 2) {   // Jauges
            arcSlot(dc, 0, :left, am, now);
            arcSlot(dc, 1, :right, am, now);
            fieldSlot(dc, 2, 130, 72, am, now);
            drawTime(dc, 135, Graphics.FONT_NUMBER_MEDIUM);
            fieldSlot(dc, 5, 130, 196, am, now);
        } else if (L == 3) {   // Grille
            drawTime(dc, 100, Graphics.FONT_NUMBER_MEDIUM);
            fieldSlot(dc, 3, 88, 158, am, now);
            fieldSlot(dc, 4, 172, 158, am, now);
            fieldSlot(dc, 5, 88, 204, am, now);
            fieldSlot(dc, 6, 172, 204, am, now);
        } else if (L == 4) {   // Épuré
            drawTime(dc, 128, Graphics.FONT_NUMBER_THAI_HOT);
            fieldSlot(dc, 5, 130, 200, am, now);
        } else if (L == 5) {   // Analogique
            fieldSlot(dc, 2, 130, 80, am, now);
            fieldSlot(dc, 3, 74, 130, am, now);
            fieldSlot(dc, 4, 186, 130, am, now);
            fieldSlot(dc, 5, 130, 184, am, now);
            drawHands(dc);
        } else {               // Analog. jauge
            arcSlot(dc, 7, :bottom, am, now);
            fieldSlot(dc, 2, 130, 80, am, now);
            fieldSlot(dc, 5, 130, 180, am, now);
            drawHands(dc);
        }
    }

    // image de fond 260×260, déjà convertie dans la palette de l'écran ; centrée si l'écran diffère
    function drawBackground(dc) {
        if (Fields.background() != 1) {
            _fond = null;   // libère la mémoire graphique
            return;
        }
        if (_fond == null) { _fond = WatchUi.loadResource(Rez.Drawables.Fond); }
        dc.drawBitmap((dc.getWidth() - _fond.getWidth()) / 2, (dc.getHeight() - _fond.getHeight()) / 2, _fond);
    }

    function fieldSlot(dc, slotIdx, x, y, am, now) {
        var id = Fields.slot(slotIdx);
        if (id == 0) { return; }
        var d = fieldData(id, am, now);
        drawField(dc, x, y, d[0], d[1], d.size() > 3 ? d[3] : WHITE);
    }

    function arcSlot(dc, slotIdx, side, am, now) {
        var id = Fields.slot(slotIdx);
        if (id == 0) { return; }
        var d = fieldData(id, am, now);
        drawGauge(dc, side, d[2], d[0], d[1]);
    }

    // donnée sur une seule ligne, discrète (date au-dessus de l'heure)
    function lineSlot(dc, slotIdx, y, am, now) {
        var id = Fields.slot(slotIdx);
        if (id == 0) { return; }
        var d = fieldData(id, am, now);
        var txt = d[0].equals("") ? d[1] : d[0] + " " + d[1];
        dc.setColor(d.size() > 3 ? d[3] : DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(130), s(y), Graphics.FONT_TINY, txt,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawTime(dc, y, font) {
        var clock = System.getClockTime();
        var hh = clock.hour;
        if (!System.getDeviceSettings().is24Hour) { hh = (hh + 11) % 12 + 1; }
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(130), s(y), font, hh.format("%02d") + ":" + clock.min.format("%02d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // graduations du cadran analogique ; on laisse le bas libre si une jauge l'occupe
    function drawTicks(dc, gapBottom) {
        for (var i = 0; i < 60; i++) {
            var a = i * 6;
            if (gapBottom && a >= 120 && a <= 240) { continue; }
            var big = (i % 5 == 0);
            var p0 = px(130, 130, big ? 112 : 121, a);
            var p1 = px(130, 130, 128, a);
            dc.setColor(big ? WHITE : TRACK, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(big ? s(4) : 1);
            dc.drawLine(s(p0[0]), s(p0[1]), s(p1[0]), s(p1[1]));
        }
        dc.setPenWidth(1);
    }

    function drawHands(dc) {
        var c = System.getClockTime();
        var ha = (c.hour % 12) * 30 + c.min * 0.5;
        var ma = c.min * 6;
        var h = px(130, 130, 62, ha);
        var m = px(130, 130, 98, ma);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(s(8));
        dc.drawLine(s(130), s(130), s(h[0]), s(h[1]));
        dc.setPenWidth(s(5));
        dc.drawLine(s(130), s(130), s(m[0]), s(m[1]));
        dc.setPenWidth(1);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(s(130), s(130), s(7));
    }

    function drawField(dc, x, y, label, value, vcol) {
        if (label.equals("")) {
            dc.setColor(vcol, Graphics.COLOR_TRANSPARENT);
            dc.drawText(s(x), s(y), Graphics.FONT_TINY, value,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(x), s(y - 9), Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(vcol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(x), s(y + 10), Graphics.FONT_TINY, value,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Arcs (angles « horloge », 0 en haut) : gauche 215°→325°, droit 145°→35°, bas 235°→125°.
    // drawArc attend des degrés trigonométriques (0 = 3 h, sens antihoraire) : deg = 90 - horloge.
    function drawGauge(dc, side, p, label, value) {
        if (p < 0) { p = 0.0; }
        if (p > 1) { p = 1.0; }
        var r = s(118);
        var start;
        var dir;
        if (side == :left) { start = 235; dir = Graphics.ARC_CLOCKWISE; }
        else if (side == :right) { start = 305; dir = Graphics.ARC_COUNTER_CLOCKWISE; }
        else { start = 215; dir = Graphics.ARC_COUNTER_CLOCKWISE; }
        var sign = dir == Graphics.ARC_CLOCKWISE ? -1 : 1;
        var end = (start + sign * 110 + 360) % 360;
        dc.setPenWidth(s(9));
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(s(130), s(130), r, dir, start, end);
        if (p > 0.01) {
            dc.setColor(_gauge, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(s(130), s(130), r, dir, start, ((start + sign * 110 * p).toNumber() + 360) % 360);
        }
        dc.setPenWidth(1);
        var x = side == :left ? 38 : (side == :right ? 222 : 130);
        var y = side == :bottom ? 218 : 121;
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(x), s(y), Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(s(x), s(y + 19), Graphics.FONT_XTINY, value,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // icône batterie rectangulaire : 4 segments, un par tranche de 25 %
    function drawBattery(dc) {
        var b = System.getSystemStats().battery;
        var n = Math.ceil(b / 25.0).toNumber();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(s(2) < 1 ? 1 : s(2));
        dc.drawRoundedRectangle(s(114), s(26), s(30), s(13), s(2));
        dc.setPenWidth(1);
        dc.fillRectangle(s(144), s(29), s(3), s(7));
        for (var i = 0; i < 4; i++) {
            dc.setColor(i < n ? (b <= 15 ? 0xFF0000 : _gauge) : TRACK, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(s(117 + i * 6.6), s(29), s(5), s(7));
        }
    }

    // ---------- fonds saisonniers ----------
    function drawSeason(dc, sea) {
        if (sea == :noel) {
            // sapin
            dc.setColor(0xAA5500, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(s(127), s(243), s(6), s(7));
            dc.setColor(0x55FF55, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[s(130), s(218)], [s(116), s(234)], [s(144), s(234)]]);
            dc.setColor(0x00AA00, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[s(130), s(226)], [s(112), s(246)], [s(148), s(246)]]);
            dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[s(130), s(212)], [s(134), s(219)], [s(126), s(219)]]);
            dc.fillPolygon([[s(126), s(215)], [s(134), s(215)], [s(130), s(222)]]);
            dc.setColor(0xFF0000, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(s(124), s(240), s(2));
            dc.fillCircle(s(131), s(229), s(2));
            dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(s(137), s(236), s(2));
        } else if (sea == :hiver) {
            dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(s(136), s(247), s(170), s(254));
            drawSkier(dc);
        } else if (sea == :printemps) {
            var heads = [[112, 228, 7, 0xFFAAFF], [122, 219, 8, WHITE], [138, 219, 8, 0xFF55AA], [148, 229, 7, 0xFFFF55], [130, 232, 6, 0xAA55FF]];
            dc.setPenWidth(s(2));
            dc.setColor(0x00AA00, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < heads.size(); i++) {
                dc.drawLine(s(130), s(252), s(heads[i][0]), s(heads[i][1]));
            }
            dc.setPenWidth(1);
            dc.setColor(0x55FF55, Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(s(117), s(238), s(5), s(3));
            dc.fillEllipse(s(143), s(238), s(5), s(3));
            for (var i = 0; i < heads.size(); i++) {
                drawFlower(dc, heads[i][0], heads[i][1], heads[i][2], heads[i][3]);
            }
            dc.setColor(0xFF0055, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[s(124), s(244)], [s(130), s(247)], [s(124), s(250)]]);
            dc.fillPolygon([[s(136), s(244)], [s(130), s(247)], [s(136), s(250)]]);
        } else if (sea == :ete) {
            dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(s(3));
            for (var a = 0; a < 360; a += 30) {
                var p0 = px(228, 34, 34, a);
                var p1 = px(228, 34, 46, a);
                dc.drawLine(s(p0[0]), s(p0[1]), s(p1[0]), s(p1[1]));
            }
            dc.setPenWidth(1);
            dc.fillCircle(s(228), s(34), s(28));
        } else {
            drawTree(dc);
        }
    }

    function seg(dc, pts, col, w) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(s(w) < 1 ? 1 : s(w));
        for (var i = 0; i + 1 < pts.size(); i++) {
            dc.drawLine(s(pts[i][0]), s(pts[i][1]), s(pts[i + 1][0]), s(pts[i + 1][1]));
        }
        dc.setPenWidth(1);
    }

    // petit skieur qui descend la pente vers la droite
    function drawSkier(dc) {
        seg(dc, [[141, 244.5], [165, 249.5]], 0xFF5500, 2);
        seg(dc, [[146, 233], [141, 247]], DIM, 1);
        seg(dc, [[156, 233], [151, 248]], DIM, 1);
        seg(dc, [[150, 246], [147, 240], [152, 236]], 0x5555FF, 3);
        seg(dc, [[155, 247], [153, 241], [152, 236]], 0x5555FF, 3);
        seg(dc, [[152, 236], [155, 228]], 0xFF0000, 5);
        seg(dc, [[154, 230], [151, 234], [146, 233]], 0xFF0000, 2);
        seg(dc, [[155, 230], [158, 234], [156, 233]], 0xFF0000, 2);
        dc.setColor(0xFFAAAA, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(s(157), s(224.5), s(3));
        dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[s(154), s(224)], [s(157), s(221)], [s(160), s(224)]]);
    }

    function leaf(dc, x, y, a, col) {
        var p0 = px(x, y, 4.5, a);
        var p1 = px(x, y, 2.5, a + 90);
        var p2 = px(x, y, 4.5, a + 180);
        var p3 = px(x, y, 2.5, a + 270);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[s(p0[0]), s(p0[1])], [s(p1[0]), s(p1[1])], [s(p2[0]), s(p2[1])], [s(p3[0]), s(p3[1])]]);
    }

    // arbre presque nu qui perd ses feuilles
    function drawTree(dc) {
        dc.setColor(0xAA5500, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[s(126), s(251)], [s(128), s(226)], [s(132), s(226)], [s(134), s(251)]]);
        var br = [[130, 236, 116, 222], [130, 231, 145, 218], [130, 227, 124, 212], [130, 227, 137, 210], [121, 226, 113, 216], [140, 223, 150, 213]];
        for (var i = 0; i < br.size(); i++) {
            seg(dc, [[br[i][0], br[i][1]], [br[i][2], br[i][3]]], 0xAA5500, 2);
        }
        var lv = [[116, 221, 30, 0xFF5500], [124, 211, -20, 0xFFAA00], [150, 212, 50, 0xFF5500], [137, 209, 0, 0xAAAA00],
                  [104, 228, 60, 0xFFAA00], [158, 226, -40, 0xFF5500], [163, 238, 80, 0xAAAA00], [99, 240, -15, 0xFF5500], [146, 232, 25, 0xFFAA00]];
        for (var i = 0; i < lv.size(); i++) { leaf(dc, lv[i][0], lv[i][1], lv[i][2], lv[i][3]); }
    }

    function drawSnow(dc, n, seed, col) {
        _seed = seed;
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < n; i++) {
            var x = 10 + rnd() * 240;
            var y = 8 + rnd() * 220;
            var z = 2 + rnd() * 3;
            if (z > 3.6) {
                for (var a = 0; a < 180; a += 60) {
                    var p0 = px(x, y, z, a);
                    var p1 = px(x, y, z, a + 180);
                    dc.drawLine(s(p0[0]), s(p0[1]), s(p1[0]), s(p1[1]));
                }
            } else {
                dc.fillCircle(s(x), s(y), 1);
            }
        }
    }

    function drawFlower(dc, x, y, r, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        for (var a = 0; a < 360; a += 72) {
            var p = px(x, y, r * 0.85, a);
            dc.fillCircle(s(p[0]), s(p[1]), s(r * 0.62));
        }
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(s(x), s(y), s(r * 0.5));
    }
}
