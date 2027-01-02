# Garmin MIP Face

**Settings → Dark theme** inverts the main face, including the clock,
battery and data fields. It is off by default.
**Settings → Dark solar** independently controls the small solar and moon
display. It is on by default, with the original white moon on a black sky.

### Data fields

Open **Settings → Data fields** on the watch face. Use **UP/DOWN** to
highlight Left, Right or Hour beside the main clock. Press **GPS** to edit,
scroll to preview a reading and press **GPS** to save. Selecting a metric
already in use swaps the two fields. **Empty** can be used more than once.
**BACK** cancels an edit or leaves the editor. In the simulator use
**Settings → Trigger App Settings**.

The hour field defaults to Garmin's total distance since midnight,
shown in km or mi according to the watch’s distance setting.
Left and Right default to elapsed time since the last completed activity
and Garmin's remaining recovery time. The face also offers

- Stress, weekly and daily intensity minutes, average resting and current
  heart rate, Body Battery and its approximate one-hour change, Pulse Ox,
  respiration rate, sleep score and calories
- Running and cycling VO₂ max, predicted 5K, 10K, half marathon and
  marathon times, and the last golf round's total strokes. Race times
  below an hour use minutes and seconds. Longer times use hours and minutes.
- Seconds, battery percentage and days, notification and alarm counts,
  phone connection and Do Not Disturb (1 on, 0 off), and next calendar
  event time in 24-hour format

Missing readings show `--`. Garmin's available complications depend on the
watch and recorded data. Seconds use a small partial update when supported.
Profile and activity history readings stay on the watch.

**Settings → Pressure alert** is on by default. A rise or fall of more
than 1 hPa over three hours temporarily replaces the Hour field, even
when set to Empty, with a directional arrow and rounded change in hPa.
This is a visual trend indicator. It does not vibrate or predict storms.
The selected reading remains visible when pressure is stable, history
is insufficient, the alert is off or the editor is open.

### Weather strip

**Settings → Weather strip** is on by default. Turn it off for larger
main time digits, fitness readings and data fields. The date remains visible.
The watch skips the weather strip's current-condition and hourly forecast
updates while it is hidden. The solar display and pressure alert retain their
independent data sources.

The strip shows outside temperature, rain probability, adaptive weather
and a status field. **Weather → Status mode** selects adaptive relief,
pressure or elevation. **Weather → Single relief time** controls the format,
and **Weather → Calm weather** defaults to elevation and also offers pressure.
**Weather → Default** selects the reading after rain.
It starts with wind speed in km/h. Other choices are feels-like temperature,
UV index, humidity and watch temperature.

The weather toggles control which readings can temporarily replace your
default when they reach their thresholds. **Top priority** wins when several
qualify. Turn off all four toggles to keep the selected reading in place.

Current conditions refresh every five minutes, or every minute when the
observations are missing or stale. A dotted underline under the outside
reading marks cached or undated conditions. If Garmin stops returning
conditions, the watch can show the last saved temperature and related
readings for up to 24 hours from observation, even after a restart.
Saved readings never trigger countdowns. The rain percentage uses
Garmin's current chance of precipitation when available, otherwise the
three-hour forecast peak. Hourly forecasts are requested at most once
every ten minutes, when that rain fallback is needed or the adaptive
status field detects fresh rain or wind of at least 15 km/h. For each active condition, the field
keeps the start time of the first two consecutive calm hours. The countdown
uses the watch clock between forecast checks. When both conditions are
active, the adaptive status field shows wind and rain countdowns side by side.
Each missing or expired estimate displays `--`.
If space is tight, they temporarily take the adaptive reading's space.
The single relief time setting applies when only one estimate is shown.

For pixel checks, open the [native-resolution simulator](http://127.0.0.1:6080/vnc.html?autoconnect=true&resize=off) at 100% browser zoom. The scaled desktop can make thin lines look uneven.

Run Docker Desktop in Linux container mode, then from the repository root run

```powershell
docker compose up -d --build
```

Open the [Garmin desktop](http://127.0.0.1:6080/vnc.html?autoconnect=true&resize=scale). The first build downloads Ubuntu 24.04, Temurin 25 and desktop packages. Startup downloads [Garmin tools under the developer agreement](https://developer.garmin.com/connect-iq/sdk/) and sets Connect IQ 9.3.1 as the initial SDK.

On first launch, sign in to SDK Manager and download **Instinct 3 Solar** in Devices. Choose the 45 mm Solar if listed separately. Leave the manager open while setup finishes. If automatic SDK installation fails, install and activate 9.3.1 in the manager. The terminal waits for the profile, creates a local development signing key, compiles the watch face and launches the simulator.

Edit source/MipApp.mc and resources/ directly or reopen in a VS Code Dev Container. Use the VS Code Command Palette (`Tasks: Run Task`) for Docker and device workflows:

- `Garmin: Start Docker Infra`
- `Garmin: Build Instinct 3 Solar 45 mm`
- `Garmin: Run in Simulator`
- `Garmin: Open Simulator`
- `Garmin: Sideload to Watch`
- `Garmin: Build and Sideload`

The build task compiles `bin/MipFace.prg` and `bin/MipFace-instinct3solar45mm.prg`, and generates `bin/manifest.xml`. The run task reloads the current build in the Docker simulator. You can also run these commands directly:

```powershell
docker compose exec simulator ciq build
docker compose exec simulator ciq run
```

For a physical Instinct 3 Solar 45 mm, connect the watch over USB and enable its storage/USB mode. Run `Garmin: Build and Sideload`. The task copies the PRG to `GARMIN/APPS` from Windows, Linux, or macOS. Windows uses a built-in PowerShell sideload script and does not require Python. Linux/macOS use `python3` for sideload. Docker Desktop does not need privileged USB access.

The sideload script accepts an explicit mount point when automatic discovery is unavailable:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File infra/sideload.ps1 -WatchPath D:\
```

On Linux or macOS, run `python3 infra/sideload.py --mount /media/GARMIN` (adjust the mount path for your system). Safely eject the watch after copying, then select the watch face on the device.

Run `ciq start` in the browser terminal to retry startup or `ciq manager` to reopen SDK Manager. The setup log lives in ~/ciq.log inside the container. The build writes bin/MipFace.prg and a device-specific copy of manifest.xml to bin/.

Stop with `docker compose down`. The garmin volume retains the SDK, device profiles, account state and ~/developer_key.der. Back up the key before using it for releases. Removing the volume erases these files. The desktop has no password and is bound to host loopback only. Keep port 6080 private.
