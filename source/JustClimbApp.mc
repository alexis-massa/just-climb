import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class JustClimbApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    // Save rather than lose a climb if the app is closed mid-session.
    function onStop(state as Dictionary?) as Void {
        $.endSession(true);
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var climbs = Climbs.all();
        var menu = new WatchUi.Menu2({:title => "Climb"});
        for (var i = 0; i < climbs.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(climbs[i].name, null, i, null));
        }
        return [menu, new ClimbMenuDelegate(climbs)];
    }
}

class ClimbMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _climbs as Array<Climbs.Climb>;

    function initialize(climbs as Array<Climbs.Climb>) {
        Menu2InputDelegate.initialize();
        _climbs = climbs;
    }

    function onSelect(item as MenuItem) as Void {
        var view = new RecordView(_climbs[item.getId() as Number]);
        WatchUi.pushView(view, new RecordDelegate(view), WatchUi.SLIDE_LEFT);
    }
}
