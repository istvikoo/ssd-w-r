# SSD W/R

A tiny native macOS app that shows how much data has been written to and read from your SSD over its lifetime.

<img src="screenshot.png" width="432" alt="SSD W/R window showing 16.645 TB written, 42.369 TB read, 0% wear and no problems reported">

- **Written**: total data written, in TB
- **Change**: how much was written over about the last week (shown from the second launch on). The app saves one reading per day, only on days you open it, so the exact starting date is shown next to the number
- **Read**: total data read, in TB
- **Wear**: the percentage of rated endurance used, as reported by the drive
- **Status**: critical warnings and media errors reported by the drive, or "No problems reported"

The app reads the values once when you open it, and quits when you close the window. Nothing runs in the background. It needs no admin password and has no third-party dependencies.

## Download

Get `SSDHealth.zip` from the [latest release](https://github.com/istvikoo/ssd-w-r/releases/latest), unzip it and move `SSDHealth.app` to your Applications folder. It requires an Apple silicon Mac with macOS 13 or later.

The app is not notarized by Apple, so macOS blocks the first launch. To allow it, try to open the app once, then go to System Settings > Privacy & Security and click **Open Anyway**. If you would rather not do that, build it yourself as described below.

## Build

Requires macOS 13 or later and the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/istvikoo/ssd-w-r.git
cd ssd-w-r
./build.sh
open build/SSDHealth.app
```

To keep the app, move `build/SSDHealth.app` to your Applications folder.

To print the raw counters in the terminal:

```bash
build/SSDHealth.app/Contents/MacOS/SSDHealth --check
```

## How it works

The numbers come from the drive's own NVMe SMART log, read through Apple's IOKit `NVMeSMARTLib` interface. One NVMe data unit is 512,000 bytes, and 1 TB is 10^12 bytes.

## Limitations

- Only the first SMART-capable NVMe drive is shown.
- Tested only on an Apple silicon Mac running macOS 27.
- The app is signed ad hoc and not notarized.

## License

[MIT](LICENSE)
