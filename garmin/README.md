# Garmin companion

This Connect IQ watch app provides manual SOS, SOS cancellation, Heads Up,
check-in, current safety state, haptics, battery heartbeat, and a ten-second
false-alarm window. It does not perform automatic seizure detection.

The face follows the app's dot-matrix style: black, a status line at the top,
a red SOS disc in a ring of dots, countdown digits that fill the ring, and the
bystander steps once an SOS is sent. If the user has turned "SOS on this
phone" off in the app, `wearableStatus` returns `sosEnabled: false` and the
watch shows SOS OFF ("Alerts still come here", "Turn on SOS in the phone app")
and offers no Send SOS action. An open SOS or Heads Up is still shown so it
can be ended.

## Pairing

1. In the Flutter app, open Profile > Safety readiness > Pair a Garmin watch.
2. Open Seizure Alert on the watch.
3. Enter the six-digit code with Up/Down and Select.
4. The watch exchanges the short-lived code for a revocable 256-bit token over
   HTTPS. The long token remains in Connect IQ secure application storage.

## Build

Install the Garmin Connect IQ SDK and configure a developer key, then run:

```powershell
monkeyc -f monkey.jungle -d fenix7 -o bin/SeizureAlert.prg -y <developer-key>
```

The target list in `manifest.xml` is intentionally small for the first device
validation pass. Add devices only after checking screen layout, input controls,
communications, and battery behaviour on that family.

## Main watch face

`watch-face/` builds **Seizure Alert Face**, a separate Connect IQ watch face.
It targets epix (Gen 2), epix Pro (Gen 2) in all three sizes, Forerunner 965,
and Venu 3. It shows the time, date, battery, and a recent safety snapshot.
The dimmed display shows the time alone.

From this directory, build both projects with the same Connect IQ developer
key so that the face can read the companion's private complication:

```powershell
New-Item -ItemType Directory -Force bin
monkeyc -f monkey.jungle -d epix2 -o bin/SeizureAlert.prg -y <developer-key>
monkeyc -f watch-face/monkey.jungle -d epix2 -o bin/SeizureAlertFace.prg -y <developer-key>
```

Use `epix2pro42mm`, `epix2pro47mm`, or `epix2pro51mm` for an epix Pro.
Install both PRGs, select **Seizure Alert Face** in the watch-face picker,
and open the paired **Seizure Alert** companion to refresh safety status.
The face labels fresh values **LAST SYNC** and prompts you to open the
companion when the snapshot is missing or expires. The companion is where you
send or cancel an SOS, start a Heads Up, or check in.
