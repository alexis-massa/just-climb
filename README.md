# just-climb

A dead-simple climbing recorder for Garmin watches.

Pick what you're doing, press start, climb, press stop. The activity is saved to Garmin Connect and synced to Strava like any other workout. No grades, no attempts, no route logging.

> **Status: in development.** There is no release yet. The first target is the original Garmin **Venu**.

## What it does

1. Open **just-climb** on your watch.
2. Pick one of:
   - **Indoor Boulder**
   - **Outdoor Boulder**
   - **Indoor Lead**
   - **Outdoor Lead**
3. Press **Start**. The watch shows the elapsed time and your heart rate.
4. Press **Stop**, then **Save** or **Discard**.

Outdoor activities turn GPS on at the start, only until the watch knows where you are (5 minutes at most), then turn it off to save battery.

## What you get in Garmin Connect and Strava

| You picked      | Garmin Connect type | Strava type |
|-----------------|---------------------|-------------|
| Indoor Boulder  | Bouldering          | Rock Climb  |
| Outdoor Boulder | Bouldering          | Rock Climb  |
| Indoor Lead     | Indoor Climbing     | Rock Climb  |
| Outdoor Lead    | Rock Climbing       | Rock Climb  |

The activity is also named after your choice (for example "Indoor Boulder"). To see that name as the title in Garmin Connect, sign in at [connect.garmin.com](https://connect.garmin.com) on a computer → profile picture → **Settings** → **Display Preferences** → **Activity Name** and choose **Location & Device Activity Name**. This only affects activities synced after you change it.

Strava does not take this title: it names the activity itself (for example "Lunch Rock Climb"). The watch has no way to change that.

## Install

> Not available yet. These steps will apply to the first release.

1. Download `just-climb.prg` from the [Releases page](https://github.com/alexis-massa/just-climb/releases).
2. Plug your watch into a computer with its USB cable.
   - **Windows:** the watch appears as a drive in File Explorer.
   - **macOS:** install [OpenMTP](https://openmtp.ganeshrvel.com/) to browse the watch.
   - **Linux:** the watch appears in your file manager (MTP).
3. Copy `just-climb.prg` into the `GARMIN/APPS` folder on the watch.
4. Unplug the watch. **just-climb** now appears in your activity list.

To uninstall, delete the file from `GARMIN/APPS`.

## Supported watches

| Watch              | Status  |
|--------------------|---------|
| Venu (2019)        | Planned |

Want your watch added? [Open an issue](https://github.com/alexis-massa/just-climb/issues).

## For developers

See [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) to install the SDK, build, test and run the app.

## License

[MIT](LICENSE)
