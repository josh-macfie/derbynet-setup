# Race Day Operations Guide

This guide covers everything from arriving at the venue to final results.
For system/technical reference see [README.md](README.md).

---

## Pre-Race Checklist

- [ ] Laptop charged or plugged in
- [ ] K2 Fast Track timer track powered on
- [ ] RJ11 cable connected: track → Prolific USB adapter → laptop USB port
- [ ] WSL terminal open

---

## 1. Start the Stack

```bash
~/derby/start-race.sh
```

Expected output:
```
[1/3] Starting DerbyNet... OK
[2/3] Attaching USB timer via usbipd-win... OK
[3/3] Starting derby-timer.jar... OK
      *** Identified as a(n) FastTrack
```

Open **http://localhost** in your browser. The terminal is now free.

---

## 2. First-Time Database Setup (once per year / new season)

> Skip this section if a database already exists and you're continuing a season.

1. Go to **http://localhost/setup.php**
2. Click **Choose Database**
3. Enter a name (e.g. `2026 Pack 123 Pinewood Derby`) → Create
4. Set number of lanes to match your track
5. Complete the wizard

---

## 3. Add Racers (Roster)

Navigate from the main menu to **Roster** or go to **http://localhost/checkin.php**

### Adding dens/ranks first
Before adding racers, set up your rank/den structure:
- Go to **Setup → Ranks** (or equivalent in the menu)
- Add each den (e.g. Lions, Tigers, Wolves, Bears, Webelos, Scouts BSA)

### Adding individual racers
For each racer you need:
- **Car number** — the number on the car's weight sticker or assigned by you
- **Racer name** — first name, last name or both
- **Den/Rank** — which group they belong to

Options for adding racers:
- **Manual entry** — Add one at a time through the web UI
- **CSV import** — Upload a spreadsheet (Setup → Import Roster). Format: `firstname, lastname, carnumber, rank`

### Check-in on race day
As racers arrive, mark them as present at **http://localhost/checkin.php**.
Only checked-in racers are included in the schedule.

---

## 4. Build the Race Schedule

After all racers are checked in:

1. Go to **Setup → Schedule** (or the Schedule section in the menu)
2. Choose your scheduling format:
   - **Perfect-N** — each car races in each lane exactly once (recommended)
   - **Round Robin** — each car races against every other car
3. Click **Generate Schedule**
4. Review the heat list — verify car count and lane assignments look right
5. **Lock the schedule** before racing begins

> Do not add or remove racers after locking the schedule.

---

## 5. Run the Race

Go to **http://localhost/coordinator.php** or the Racing section.

### Heat flow
1. **Load next heat** — DerbyNet shows which cars go in which lanes
2. **Place cars on track** — match car numbers to lane assignments on screen
3. **Release the gate** — cars run down the track
4. **Timer auto-records results** — finish times appear automatically within 1-2 seconds
5. **Verify results** — confirm times look reasonable (typical: 2.5–4.5 seconds)
6. **Advance to next heat** — click Next Heat and repeat

### If the timer doesn't record a result
- Check the timer log: `tail -f ~/derby/timer-*.log`
- Verify the K2 track is still powered (LED should be on)
- Check the RJ11 cable connection
- You can manually enter times if needed — click the time field

### If a car derails or needs a re-run
- DerbyNet has a re-run option on the heat screen
- Do not advance to the next heat until the re-run is recorded

---

## 6. During the Race — Displays

| URL | Put on... |
|-----|-----------|
| `http://localhost/coordinator.php` | Race director's laptop |
| `http://localhost/kiosk.php` | Projector / audience screen |
| `http://localhost/standings.php` | Second monitor (optional) |

The kiosk page auto-refreshes and shows the last heat results and current standings.

---

## 7. Awards and Results

After all heats are complete:

- **Overall standings**: http://localhost/standings.php
- **Results by rank/den**: available in the Results section of the menu
- **Print results**: Setup → Print (or the print icon in the menu)
- **Export**: Setup → Export for a spreadsheet-friendly format

---

## 8. Shut Down

```bash
~/derby/stop-race.sh
```

Output confirms derby-timer.jar stopped and DerbyNet container stopped.
Race data is saved automatically — nothing is lost on shutdown.

---

## Notes / Things to Document As You Go

Use this section to record anything specific to your pack's setup:

- Number of lanes: ___
- Database name: ___
- Typical heat time range: ___
- Any quirks with the timer or track: ___
- Racer import CSV location: ___
- Pack-specific scheduling rules: ___

---

## Backup After Race Day

```bash
cp -r ~/derbynet-data ~/derbynet-data-backup-$(date +%Y%m%d)
```

Store the backup somewhere safe (external drive, cloud storage).
