# Mac Power Meter

**English** · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [MIT](LICENSE)

See your Intel Mac's current power draw in the menu bar and track how much energy it uses on AC and battery. The meter runs locally with no account, network requests or third-party runtime dependencies.

<img src="panel-en.png" width="350" alt="English panel showing system power, fan speeds, energy totals and notes">

## Build and run

Requires macOS 15 or later on an Intel Mac, a readable AppleSMC `PSTR` sensor, and Xcode Command Line Tools with Swift and a macOS 15 or later SDK. Tested on an Intel MacBook Pro. Other models may expose different sensors. Apple silicon is untested.

Download or clone this repository. From the folder containing `build.sh`, run

```sh
zsh build.sh
open build/MacPowerMeter.app
```

The script builds an x86_64 app, signs it locally with an ad hoc signature and runs the metering tests. For everyday use, quit the test copy, move the app to Applications and open it there. To start it at login, add it under **System Settings → General → Login Items & Extensions → Open at Login**. Run only one copy at a time.

## Use

- Click the wattage to open or close the panel. Right-click to choose English, 简体中文 or the system language, or to quit.
- AC and battery each show accumulated kWh and measured time. Total adds both values. Fan speeds appear when available and are read only while the panel is open.
- Start a named note to track whole-machine consumption across power changes. Ending the note saves it. Resetting totals keeps all notes, including an active one.

## What the numbers mean

The app samples system power about once a second and integrates successive readings over elapsed time. An average of 50 W for two hours adds 0.10000 kWh. Both totals estimate system consumption. Wall-socket draw and battery charging energy are not measured separately. Display decimals do not indicate sensor accuracy.

The app skips sleep, long gaps, missing readings and the interval crossing a power-source change. A dash means the reading is unavailable. Source detection uses macOS power-source notifications. The app does not control fans or charging.

Totals and note names stay in `~/Library/Application Support/MacPowerMeter/energy-v1.json`. The data format is compatible with earlier versions. Normal quit saves immediately. A forced shutdown may lose roughly the last 15 seconds. Relaunch resumes saved totals without estimating downtime.

## Test on hardware

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
```

These checks open the real panel using temporary records. Leave it open until each check exits. The tests in `Tests.swift` also cover switching sources, sleep gaps, resets and restoring notes.
