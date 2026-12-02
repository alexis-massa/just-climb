import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Global so the app can save it on exit.
var session as ActivityRecording.Session?;

function saveSession() as Void {
    var s = $.session;
    if (s != null) {
        if (s.isRecording()) {
            s.stop();
        }
        s.save();
        $.session = null;
    }
}

function discardSession() as Void {
    var s = $.session;
    if (s != null) {
        if (s.isRecording()) {
            s.stop();
        }
        s.discard();
        $.session = null;
    }
}

// (14, 5, false) -> "2:05"
function formatClock(hour as Number, min as Number, is24 as Boolean) as String {
    if (!is24) {
        hour = hour % 12 == 0 ? 12 : hour % 12;
    }
    return hour + ":" + min.format("%02d");
}

// 65000 -> "1:05", 3723000 -> "1:02:03"
function formatDuration(ms as Number) as String {
    var t = ms / 1000;
    var h = t / 3600;
    var m = (t / 60) % 60;
    var s = (t % 60).format("%02d");
    return h > 0 ? h + ":" + m.format("%02d") + ":" + s : m + ":" + s;
}

class RecordView extends WatchUi.View {

    private var _climb as Climbs.Climb;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _gpsTimeout as Timer.Timer = new Timer.Timer();
    private var _gps as Symbol = :off; // :searching, :ready or :failed for outdoor climbs

    function initialize(climb as Climbs.Climb) {
        View.initialize();
        _climb = climb;
        if (climb.gps) {
            // Search before START, like built-in activities. The session only records
            // positions while GPS runs, so it stays on until a fix during recording.
            _gps = :searching;
            Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
            _gpsTimeout.start(method(:gpsTimedOut), 5 * 60 * 1000, false);
        }
    }

    function onShow() as Void {
        _timer.start(method(:tick), 1000, true);
    }

    function onHide() as Void {
        _timer.stop();
    }

    function tick() as Void {
        WatchUi.requestUpdate();
    }

    // START button: start, or stop and ask what to do with the session.
    function startStop() as Void {
        var s = $.session;
        if (s == null) {
            start();
        } else if (s.isRecording()) {
            s.stop();
            var menu = new WatchUi.Menu2({:title => "Done?"});
            menu.addItem(new WatchUi.MenuItem("Save", null, :save, null));
            menu.addItem(new WatchUi.MenuItem("Resume", null, :resume, null));
            menu.addItem(new WatchUi.MenuItem("Discard", null, :discard, null));
            WatchUi.pushView(menu, new StopMenuDelegate(), WatchUi.SLIDE_UP);
        } else {
            s.start();
        }
        WatchUi.requestUpdate();
    }

    private function start() as Void {
        var options = {
            :name => _climb.name,
            :sport => Activity.SPORT_ROCK_CLIMBING,
            :subSport => _climb.subSport as Activity.SubSport,
        };
        try {
            $.session = ActivityRecording.createSession(options);
        } catch (e) {
            // Older firmware may reject the climbing sub-sports; still record as climbing.
            options[:subSport] = Climbs.SUB_SPORT_GENERIC as Activity.SubSport;
            $.session = ActivityRecording.createSession(options);
        }
        ($.session as ActivityRecording.Session).start();
        if (_gps == :searching || _gps == :ready) {
            // (Re)arm in case the pre-start search timed out while waiting for START.
            Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
            _gpsTimeout.stop();
            _gpsTimeout.start(method(:gpsTimedOut), 5 * 60 * 1000, false);
        }
    }

    function onPosition(info as Position.Info) as Void {
        if (info.accuracy < Position.QUALITY_USABLE) {
            return;
        }
        if (_gps == :searching) {
            _gps = :ready;
            if (Attention has :vibrate) {
                Attention.vibrate([new Attention.VibeProfile(75, 400)]);
            }
            WatchUi.requestUpdate();
        }
        var s = $.session;
        if (s != null && s.isRecording()) {
            stopGps(); // a fix is now in the activity
        }
    }

    function gpsTimedOut() as Void {
        stopGps();
        if (_gps == :searching) {
            _gps = :failed;
        }
    }

    function stopGps() as Void {
        _gpsTimeout.stop();
        Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var info = Activity.getActivityInfo();
        var ms = (info != null && info.timerTime != null) ? info.timerTime as Number : 0;
        var hr = (info != null) ? info.currentHeartRate : null;
        var kcal = (info != null) ? info.calories : null;
        var ascent = (info != null) ? info.totalAscent : null;
        var settings = System.getDeviceSettings();
        var clock = System.getClockTime();
        var s = $.session;
        var status = (s != null && !s.isRecording()) ? "Paused"
            : _gps == :searching ? "Searching GPS"
            : s == null ? (_gps == :ready ? "GPS ready" : "Press START")
            : _gps == :failed ? "No GPS" : "";

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 8 / 100, Graphics.FONT_TINY, formatClock(clock.hour, clock.min, settings.is24Hour), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 19 / 100, Graphics.FONT_SMALL, _climb.name, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(w / 2, h * 42 / 100, Graphics.FONT_NUMBER_HOT, formatDuration(ms), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 57 / 100, Graphics.FONT_MEDIUM, (hr != null ? hr : "--") + " bpm", Graphics.TEXT_JUSTIFY_CENTER);
        if (_climb.subSport != Climbs.SUB_SPORT_BOULDERING) {
            // Ascent means metres climbed on lead; on boulders it is just noise.
            var feet = settings.elevationUnits == System.UNIT_STATUTE;
            var a = ascent != null ? (feet ? ascent * 3.28084 : ascent).toNumber() : null;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 68 / 100, Graphics.FONT_SMALL, "+" + (a != null ? a : "--") + (feet ? " ft" : " m"), Graphics.TEXT_JUSTIFY_CENTER);
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 77 / 100, Graphics.FONT_XTINY, (kcal != null ? kcal : "--") + " kcal", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(_gps == :ready && s == null ? Graphics.COLOR_GREEN : Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 85 / 100, Graphics.FONT_XTINY, status, Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class RecordDelegate extends WatchUi.BehaviorDelegate {

    private var _view as RecordView;

    function initialize(view as RecordView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // Buttons only, no screen taps: chalky hands and wall contact would stop the timer.
    function onKey(evt as KeyEvent) as Boolean {
        if (evt.getKey() == WatchUi.KEY_ENTER) {
            _view.startStop();
            return true;
        }
        return false;
    }

    // BACK leaves only before the climb starts; after that, use START → Save/Discard.
    function onBack() as Boolean {
        if ($.session != null) {
            return true;
        }
        _view.stopGps(); // leaving before START
        return false;
    }
}

class StopMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :save) {
            $.saveSession();
            System.exit();
        } else if (id == :resume) {
            ($.session as ActivityRecording.Session).start();
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else {
            WatchUi.pushView(new WatchUi.Confirmation("Discard climb?"), new DiscardDelegate(), WatchUi.SLIDE_UP);
        }
    }
}

class DiscardDelegate extends WatchUi.ConfirmationDelegate {

    function initialize() {
        ConfirmationDelegate.initialize();
    }

    function onResponse(response as Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            $.discardSession();
            System.exit();
        }
        return true;
    }
}
