# Development

just-climb is a [Connect IQ](https://developer.garmin.com/connect-iq/) device app written in Monkey C.

## 1. Install the SDK (Linux)

These steps target Ubuntu/Debian. Windows and macOS work the same way with the matching downloads.

### Java

The Monkey C compiler needs Java 17 or newer:

```bash
sudo apt install openjdk-17-jre
java -version
```

### Connect IQ SDK Manager

1. You need a free Garmin account.
2. Download the **SDK Manager for Linux** from <https://developer.garmin.com/connect-iq/sdk/>.
3. Unzip it somewhere permanent, for example `~/garmin/sdkmanager`, and run it:

   ```bash
   ~/garmin/sdkmanager/bin/sdkmanager
   ```

4. Sign in. In the **SDK** tab download the latest SDK and click **Use as Active SDK**.
5. In the **Devices** tab download **Venu**.

The SDK lands in `~/.Garmin/ConnectIQ/Sdks/` and device files in `~/.Garmin/ConnectIQ/Devices/`.

If the SDK Manager or the simulator does not start, a system library is usually missing. Run the binary from a terminal and install the library named in the error (often a `libwebkit2gtk` or `libusb` package).

### Put the SDK on your PATH

The active SDK's path is written to `~/.Garmin/ConnectIQ/current-sdk.cfg`. Add this to `~/.bashrc`:

```bash
export PATH="$PATH:$(cat ~/.Garmin/ConnectIQ/current-sdk.cfg)bin"
```

Open a new terminal and check:

```bash
monkeyc --version
```

### VS Code (optional)

Install the **Monkey C** extension (`garmin.monkey-c`), then run **Monkey C: Verify Installation** from the command palette.

## 2. Developer key

Every build is signed with your own private key. Create it once:

```bash
mkdir -p ~/garmin
openssl genrsa -out ~/garmin/developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in ~/garmin/developer_key.pem -out ~/garmin/developer_key.der -nocrypt
```

On a second computer, copy `~/garmin/developer_key.der` over (USB stick, password manager) instead of making a new key. Builds signed with different keys install as different apps.

**Never commit the key.** `.gitignore` already excludes `*.der` and `*.pem`.

## 3. Build, test, run

Build for the Venu:

```bash
monkeyc -d venu -f monkey.jungle -y ~/garmin/developer_key.der -o bin/just-climb.prg -l 3
```

`-l 3` turns on strict type checking, the same level CI uses.

Run the unit tests in the simulator:

```bash
monkeyc -d venu -f monkey.jungle -y ~/garmin/developer_key.der -o bin/test.prg -l 3 --unit-test
connectiq &
monkeydo bin/test.prg venu /t
```

Or run the tests without installing the SDK, using the same community image as CI ([matco/connectiq-tester](https://github.com/matco/connectiq-tester)):

```bash
docker run --rm -v "$PWD":/app -w /app ghcr.io/matco/connectiq-tester:latest venu
```

Run the app in the simulator:

```bash
connectiq &
monkeydo bin/just-climb.prg venu
```

Releases: publish a GitHub release and the `Release` workflow attaches `just-climb.prg` to it.

Install on a real watch: copy `bin/just-climb.prg` to `GARMIN/APPS` on the watch (see the [README](../README.md#install)).

## Project layout

| Path | What |
|------|------|
| `source/Climbs.mc` | The four climb types: name, FIT sub-sport, GPS on/off |
| `source/JustClimbApp.mc` | App entry and the climb picker menu |
| `source/RecordView.mc` | Timer/heart-rate screen, recording, Save/Resume/Discard |
| `tests/Tests.mc` | Unit tests (`(:test)` functions, stripped from release builds) |

## Known platform limits (original Venu, API 3.3)

- `Activity.SPORT_ROCK_CLIMBING` (31) is available.
- `SUB_SPORT_INDOOR_CLIMBING` (68) and `SUB_SPORT_BOULDERING` (69) only exist from API 4.1.6. We pass the raw numbers instead. The Venu accepts 69 (tested); 68 is not tested yet. If the watch rejects one, the app falls back to generic climbing.
- The session `:name` shows as the Garmin Connect title only with the "Location & Device Activity Name" display preference. Max 15 characters.
- A `LOCATION_ONE_SHOT` fix is **not** written to the activity (tested on a Venu). Outdoor climbs keep GPS on until the first usable fix, 5 minutes at most.
