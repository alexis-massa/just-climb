import Toybox.Lang;
import Toybox.Test;

(:test)
function climbsMapToExpectedFitTypes(logger as Logger) as Boolean {
    var c = Climbs.all();
    Test.assertEqual(c.size(), 4);
    Test.assertEqual(c[0].subSport, 69); // Indoor Boulder  -> Bouldering
    Test.assertEqual(c[1].subSport, 69); // Outdoor Boulder -> Bouldering
    Test.assertEqual(c[2].subSport, 68); // Indoor Lead     -> Indoor Climbing
    Test.assertEqual(c[3].subSport, 0);  // Outdoor Lead    -> Rock Climbing
    return true;
}

(:test)
function onlyOutdoorClimbsUseGps(logger as Logger) as Boolean {
    for (var i = 0; i < Climbs.all().size(); i++) {
        var c = Climbs.all()[i];
        Test.assertEqualMessage(c.gps, c.name.find("Outdoor") == 0, c.name);
    }
    return true;
}

(:test)
function climbNamesFitGarminLimit(logger as Logger) as Boolean {
    var c = Climbs.all();
    for (var i = 0; i < c.size(); i++) {
        Test.assertMessage(c[i].name.length() <= 15, c[i].name);
    }
    return true;
}

(:test)
function formatsDuration(logger as Logger) as Boolean {
    Test.assert(formatDuration(0).equals("0:00"));
    Test.assert(formatDuration(65000).equals("1:05"));
    Test.assert(formatDuration(3723000).equals("1:02:03"));
    return true;
}

(:test)
function formatsClock(logger as Logger) as Boolean {
    Test.assert(formatClock(14, 5, true).equals("14:05"));
    Test.assert(formatClock(14, 5, false).equals("2:05"));
    Test.assert(formatClock(0, 30, false).equals("12:30"));
    Test.assert(formatClock(12, 0, false).equals("12:00"));
    return true;
}
