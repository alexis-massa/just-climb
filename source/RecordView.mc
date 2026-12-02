import Toybox.Activity;
import Toybox.ActivityRecording;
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

    function initialize(climb as Climbs.Climb) {
        View.initialize();
        _climb = climb;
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
        if (_climb.gps) {
            // A one-shot fix is not written to the activity; the session only records
            // positions while GPS runs, so keep it on until a good fix, 5 min at most.
            Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
            _gpsTimeout.start(method(:stopGps), 5 * 60 * 1000, false);
        }
    }

    function onPosition(info as Position.Info) as Void {
        if (info.accuracy >= Position.QUALITY_USABLE) {
            stopGps();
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
        var s = $.session;
        var status = s == null ? "Press START" : (s.isRecording() ? "" : "Paused");

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 22 / 100, Graphics.FONT_SMALL, _climb.name, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(w / 2, h / 2, Graphics.FONT_NUMBER_HOT, formatDuration(ms), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 65 / 100, Graphics.FONT_MEDIUM, hr != null ? hr + " bpm" : "-- bpm", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 80 / 100, Graphics.FONT_TINY, status, Graphics.TEXT_JUSTIFY_CENTER);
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
        return $.session != null;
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
