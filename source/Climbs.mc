import Toybox.Lang;

module Climbs {

    // Raw FIT sub-sports: the Venu (API 3.3) predates Activity.SUB_SPORT_INDOOR_CLIMBING
    // and SUB_SPORT_BOULDERING, which arrived in API 4.1.6.
    const SUB_SPORT_GENERIC = 0;
    const SUB_SPORT_INDOOR_CLIMBING = 68;
    const SUB_SPORT_BOULDERING = 69;

    class Climb {
        var name as String;     // menu label and saved activity name (Garmin max: 15 chars)
        var subSport as Number;
        var gps as Boolean;     // take one GPS fix at start to place the crag

        function initialize(name as String, subSport as Number, gps as Boolean) {
            self.name = name;
            self.subSport = subSport;
            self.gps = gps;
        }
    }

    function all() as Array<Climb> {
        return [
            new Climb("Indoor Boulder", SUB_SPORT_BOULDERING, false),
            new Climb("Outdoor Boulder", SUB_SPORT_BOULDERING, true),
            new Climb("Indoor Lead", SUB_SPORT_INDOOR_CLIMBING, false),
            new Climb("Outdoor Lead", SUB_SPORT_GENERIC, true),
        ];
    }
}
