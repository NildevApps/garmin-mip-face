# Garmin MIP Face

### Third-row controls

In the watch face's on-device settings, open **Data row**. Use **UP/DOWN**
to highlight the left or right slot, then press **GPS** to edit. Scroll with
**UP/DOWN** to see each metric in place. **GPS** saves the preview. Choosing
the other slot's metric swaps the pair. **BACK** cancels an edit or leaves
the row editor. In the simulator use **Settings → Trigger App Settings**.

The stopwatch shows time since the latest completed activity available on
the watch, estimated from its start and duration. It shows whole minutes
for the first hour, hours up to 99, then days. The hourglass shows Garmin's
remaining recovery estimate. Other options are stress, weekly intensity
minutes and average resting heart rate. Missing readings show `--`.
The UserProfile permission supplies activity history and average resting
heart rate. The face uses these readings locally.

### Weather beside the hour

**Weather → Default** selects the reading beside the hour. It starts with
wind speed in km/h. You can also choose feels-like temperature, UV index,
humidity or watch temperature. Missing readings show `--`.

The weather toggles control which readings can temporarily replace your
default when they reach their thresholds. **Top priority** wins when several
qualify. Turn off all four toggles to keep the selected reading in place.

Current conditions refresh every five minutes, or every minute when the
observations are missing or stale. A dotted underline under the outside
reading marks cached or undated conditions. The rain percentage uses
Garmin's current chance of precipitation when available, otherwise the
three-hour forecast peak. Hourly forecasts are requested at most once
every ten minutes, when that rain fallback is needed or the adaptive
footer detects fresh rain or wind of at least 15 km/h. For each active condition, the footer
keeps the start time of the first two consecutive calm hours. The countdown
uses the watch clock between forecast checks.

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
