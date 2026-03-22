# DerbyNet Pinewood Derby — System Reference

## Overview

```
Windows Hardware
  └── Prolific PL2303GT (COM4, BusID 1-8)
        └── usbipd-win → /dev/ttyUSB0 (WSL2)
              └── derby-timer.jar  (K2 FastTrack, headless)
                    └── HTTP → DerbyNet Docker container (port 80)
                          └── Browser: http://localhost
```

**For race-day operations, see [RACE-DAY.md](RACE-DAY.md).**

---

## File Layout

```
~/derby/
├── README.md          ← system reference (this file)
├── RACE-DAY.md        ← step-by-step race day operations guide
├── start-race.sh      ← starts the full stack, returns terminal
├── stop-race.sh       ← cleanly stops everything
└── derby-timer.jar    ← timer bridge: serial port → DerbyNet

~/derbynet-data/       ← persistent race database (SQLite + car images)
                          DO NOT DELETE — this is your race history
```

---

## Daily Usage

```bash
~/derby/start-race.sh   # start everything
~/derby/stop-race.sh    # stop everything
```

Monitor the timer connection live:
```bash
tail -f ~/derby/timer-*.log
```

Open in browser: **http://localhost**

---

## One-Time Setup (already completed)

### Windows side
- **usbipd-win v5.3.0** installed via winget
- BusID **1-8** (Prolific PL2303GT, COM4) bound — one-time Admin command:
  ```powershell
  usbipd bind --busid 1-8
  ```

### WSL side
- Docker container `derbynet` created from `jeffpiazza/derbynet_server`
- Data volume correctly mounted: `~/derbynet-data` → `/var/lib/derbynet` in container
- Container restart policy: **manual** (start-race.sh controls it)
- Java JRE installed (`default-jre-headless`)
- User `joshua` in `dialout` group (serial port access)
- DerbyNet initial database configured via `http://localhost/setup.php`

---

## Hardware

| Component | Detail |
|-----------|--------|
| Timer | MicroWizard K2 Fast Track |
| Protocol | FastTrack K-series |
| Adapter | Prolific PL2303GT USB-Serial |
| Windows port | COM4 |
| WSL device | `/dev/ttyUSB0` |
| Connection | RJ11 cable between track and adapter |

---

## Persistent Storage

`~/derbynet-data/` on WSL is bind-mounted into the container. All race data
(SQLite database, car images, results) lives here and survives:
- Container stops and restarts
- `docker rm` / image updates
- WSL reboots

**Back this up before race day:**
```bash
cp -r ~/derbynet-data ~/derbynet-data-backup-$(date +%Y%m%d)
```

Timer logs accumulate in `~/derby/timer-*.log` — safe to delete old ones.

---

## Plug/Unplug Behavior

`start-race.sh` uses `--auto-attach` via usbipd-win, which runs as a background
Windows process and automatically re-attaches the adapter on replug.

| Event | Result |
|-------|--------|
| Unplug | `/dev/ttyUSB0` disappears, derby-timer.jar will log errors |
| Replug | Device reappears in WSL within ~1 second |
| Timer after replug | Run `stop-race.sh` then `start-race.sh` to reconnect |

Best practice: keep the adapter plugged in for the entire race session.

---

## Troubleshooting

### `usbipd` not found in PowerShell
Open a new PowerShell window — the installer updated PATH but existing sessions don't see it.

### `/dev/ttyUSB0` doesn't appear
```powershell
# Windows PowerShell
usbipd list   # verify BusID 1-8 shows "Shared"
usbipd bind --busid 1-8   # re-bind if needed (requires Admin)
```

### DerbyNet won't start
```bash
docker logs derbynet
docker ps -a
docker start derbynet
```

### Permission denied on `/dev/ttyUSB0`
```bash
groups   # verify 'dialout' is listed
sudo usermod -aG dialout joshua   # if not — then log out and back in
```

### Timer not receiving finish times
1. Check RJ11 cable at both ends
2. Verify K2 track is powered on
3. Power-cycle the K2 track
4. Check log: `tail -f ~/derby/timer-*.log`

### Start completely fresh (wipe all race data)
```bash
~/derby/stop-race.sh
rm -rf ~/derbynet-data/*
~/derby/start-race.sh
# Then visit http://localhost/setup.php to create a new database
```

---

## Updates

### Update DerbyNet image
```bash
~/derby/stop-race.sh
docker pull jeffpiazza/derbynet_server
docker rm derbynet
docker run -d --name derbynet --restart no -p 80:80 \
  -v ~/derbynet-data:/var/lib/derbynet \
  jeffpiazza/derbynet_server
```
Race data in `~/derbynet-data/` is preserved.

### Update derby-timer.jar
```bash
curl -L -o ~/derby/derby-timer.jar https://derbynet.org/download/derby-timer.jar
```
