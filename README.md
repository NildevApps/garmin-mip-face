# Garmin MIP Face

For pixel checks, open the [native-resolution simulator](http://127.0.0.1:6080/vnc.html?autoconnect=true&resize=off) at 100% browser zoom. The scaled desktop can make thin lines look uneven.

Run Docker Desktop in Linux container mode, then from the repository root run

```powershell
docker compose up -d --build
```

Open the [Garmin desktop](http://127.0.0.1:6080/vnc.html?autoconnect=true&resize=scale). The first build downloads Ubuntu 24.04, Temurin 25 and desktop packages. Startup downloads [Garmin tools under the developer agreement](https://developer.garmin.com/connect-iq/sdk/) and sets Connect IQ 9.3.1 as the initial SDK.

On first launch, sign in to SDK Manager and download **Instinct 3 Solar** in Devices. Choose the 45 mm Solar if listed separately. Leave the manager open while setup finishes. If automatic SDK installation fails, install and activate 9.3.1 in the manager. The terminal waits for the profile, creates a local development signing key, compiles the watch face and launches the simulator.

Edit source/MipApp.mc and resources/ directly or reopen in a VS Code Dev Container. With the simulator open, rebuild and load your changes using

```powershell
docker compose exec simulator ciq run
```

Run `ciq start` in the browser terminal to retry startup or `ciq manager` to reopen SDK Manager. The setup log lives in ~/ciq.log inside the container. The build writes bin/MipFace.prg and a device-specific copy of manifest.xml to bin/.

Stop with `docker compose down`. The garmin volume retains the SDK, device profiles, account state and ~/developer_key.der. Back up the key before using it for releases. Removing the volume erases these files. The desktop has no password and is bound to host loopback only. Keep port 6080 private.
