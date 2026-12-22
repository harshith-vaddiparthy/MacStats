<p align="center">
  <img src=".github/pr-screenshots/macstats/macstats-icon.png" width="112" alt="MacStats silver gauge">
</p>

<h1 align="center">MacStats</h1>

<p align="center">CPU load, memory use and free disk space in the Mac menu bar.</p>

<p align="center">
  <a href="https://macstats.harshith.com/">Explore MacStats</a> · <a href="#build-and-run">Build and run</a> · <a href="#using-macstats">Using MacStats</a> · <a href="LICENSE">MIT license</a>
</p>

<p align="center">
  <img src="docs/screens/cpu-dark.webp" width="220" alt="CPU history, per-core activity and frequency in Dark appearance">
  <img src="docs/screens/memory-light.webp" width="220" alt="RAM usage, compression and pressure in Light appearance">
  <img src="docs/screens/network-dark.webp" width="220" alt="Network transfer rates and connection history in Dark appearance">
</p>

I built MacStats on top of [Stats](https://github.com/exelban/stats) and use it to keep an eye on my Mac during builds. You can use, modify and share it under the [MIT license](LICENSE). [Try the menu bar in your browser](https://macstats.harshith.com/#demo). The screenshots use the native views with sample readings and the process list hidden.

## Install MacStats

The [MacStats 1.2.0 preview](https://github.com/harshith-vaddiparthy/MacStats/releases/download/v1.2.0/MacStats.dmg) contains a universal build for Apple silicon and Intel. Open the DMG, drag MacStats onto Applications, eject the disk image and open the app from Applications.

This build is locally signed and lacks Apple notarization. Gatekeeper rejected it during verification. If macOS blocks launch, [build from source](#build-and-run).

## Using MacStats

### When a Mac feels slow

1. Click **CPU**. Compare the current load with the history graph. A tall spike at the start of an export can drop away as soon as the work finishes.
2. Check the per-core bars and the process list. The Activity Monitor button opens the macOS tool for a closer look.
3. Click **RAM** to see how much memory applications, wired memory, and compressed memory occupy. Check memory pressure before deciding which apps to close.

### Before a large export

Open **Disk** and check the destination volume’s free space. Watch read and write activity while the export runs. Click **Network** if you also want to see transfer rates during an upload.

### Set up your menu bar

- On first launch, choose one of four layouts, then review the available widgets and decide whether to start at login. Use Back to adjust your choice before finishing.
- Open a module and use the upper-right control to reach its settings. Switch modules on or off, select a percentage or graph, and drag widgets into your preferred order.
- Choose **Combined modules** in Settings to group readings under one menu item. Open MacStats from Applications to get back to Settings.
- Choose whether to start at login. Light, Dark, and Auto follow macOS. The panels use native AppKit Liquid Glass on macOS 26 and later. Older systems use standard AppKit materials.

Other modules include GPU, battery, sensors, Bluetooth accessories and clocks. Available readings depend on the hardware and the permissions granted.

## Build and run

Download the [source ZIP](https://github.com/harshith-vaddiparthy/MacStats/archive/refs/tags/v1.2.0.zip) and unpack it, or clone the repository below. You’ll need a Mac and Xcode 26 or later with Icon Composer. The main app targets macOS 12 or later. Xcode 27 enables interactive glass on macOS 27.

```sh
git clone https://github.com/harshith-vaddiparthy/MacStats.git
cd MacStats
make build
open build/Build/Products/Release/MacStats.app
```

For development, open [MacStats.xcodeproj](MacStats.xcodeproj), select the **MacStats** scheme and **My Mac**, then press **⌘R**. For everyday use, copy the built app into Applications before enabling launch at login.

The default build is signed locally. **Check for update** opens [this repository’s releases](https://github.com/harshith-vaddiparthy/MacStats/releases). From 1.2 onward, updates are manual only. The app does not download or replace itself, even if an older installation used the silent update option.

### Package a disk image

After `make build`, install `dmgbuild==1.6.5` in a Python virtual environment and activate it. Run the following from the repository root.

```sh
make prepare-dmg DMG_APP="$PWD/build/Build/Products/Release/MacStats.app"
```

The default packaging input is the exported `build/MacStats.app`. The disk image preserves the input app’s signature and places an Applications shortcut beside it.

For a local universal preview, build with both `arm64` and `x86_64` and run `bash Kit/scripts/verify-distribution.sh --local MacStats.dmg`. This checks the disk image, bundle identity, app version, architectures, signature integrity and Applications shortcut. **It does not establish distribution readiness.**

Before a production direct release, sign with Developer ID Application, notarize and staple the app, package it, then run `make verify-distribution`. This stricter gate requires a valid Developer ID signature, a stapled app ticket and Gatekeeper acceptance. It is not Mac App Store validation.

## Test

```sh
xcodebuild -project MacStats.xcodeproj -scheme MacStats -destination 'platform=macOS' test
make test-smc
python3 Kit/scripts/i18n.py
python3 Kit/scripts/i18n.py scan
```

To exercise the static website without a server, use Node 22 and a temporary Playwright install:

```sh
tools=$(mktemp -d)
npm install --prefix "$tools" --no-fund --no-audit playwright@1.61.0
"$tools/node_modules/.bin/playwright" install chromium
NODE_PATH="$tools/node_modules" node Tests/website.cjs
```

The smoke test covers 320 to 1440 px, both appearances, all four panels, the guided tour, keyboard and focus handling, image loading, setup, and download targets. Set `MACSTATS_CHECK_LIVE=1` to run against the deployed website instead of local files.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| A reading is missing | Open Settings and check the module and its widgets. On macOS 26 or later, also check System Settings → Menu Bar → MacStats. |
| Desktop widgets are blank | Enable macOS widgets in MacStats Settings. The app and extension need a matching app group. |
| Wi-Fi name shows Unknown | Check System Settings → Privacy & Security → Location Services if you want the network name displayed. |
| A temperature sensor is missing | The chip and Mac model determine which readings are available. A sensor can cover a cluster of cores. |
| Web connectivity checks are paused | Version 1.2 requires HTTPS. If your saved URL starts with `http://`, set a valid HTTPS URL and port in Network → Connectivity host. Clear the field to disable checking. |

## Data and permissions

MacStats stores its local readings under `~/Library/Application Support/MacStats` and preferences under `vc.harshith.macstats`. Public IP lookup defaults off in 1.2. The Network module can still check connectivity against a configured host (by default, `1.1.1.1`). Clear the host to stop that check. Web checks use HTTPS. System Stats is an optional third-party service. The legacy fan helper requires separate signing and authorization. See the [privacy policy](https://macstats.harshith.com/privacy.html).

## Contributing

Open an [issue](https://github.com/harshith-vaddiparthy/MacStats/issues) with your macOS version, chip, module and reproduction steps. For interface changes, include a screenshot in both appearances with any private details hidden. Run the checks above before sending a pull request.

## Credits

MacStats is derived from [Stats 3.1.5](https://github.com/exelban/stats/tree/v3.1.5), originally developed by Serhiy Mytrovtsiy and contributors. This edition adds native glass panels, a neutral chart palette and a layered gauge icon. The original copyright and permission notice are in [LICENSE](LICENSE). Release bundles also include the [LevelDB](Kit/lldb/LICENSE.txt) and [Snappy](Kit/lldb/Snappy-LICENSE.txt) notices.

The website uses [Manrope](docs/fonts/manrope-OFL.txt) and [Phosphor Icons](docs/icons/LICENSE.txt), served locally.

## Supported languages
- English
- Polski
- Українська
- Русский
- 中文 (简体) (thanks to [chenguokai](https://github.com/chenguokai), [Tai-Zhou](https://github.com/Tai-Zhou), and [Jerry](https://github.com/Jerry23011))
- Türkçe (thanks to [yusufozgul](https://github.com/yusufozgul) and [setanarut](https://github.com/setanarut))
- 한국어 (thanks to [escapeanaemia](https://github.com/escapeanaemia) and [iamhslee](https://github.com/iamhslee))
- German (thanks to [natterstefan](https://github.com/natterstefan) and [aneitel](https://github.com/aneitel))
- 中文 (繁體) (thanks to [iamch15542](https://github.com/iamch15542) and [jrthsr700tmax](https://github.com/jrthsr700tmax))
- Spanish (thanks to [jcconca](https://github.com/jcconca))
- Vietnamese (thanks to [HXD.VN](https://github.com/xuandung38))
- French (thanks to [RomainLt](https://github.com/RomainLt))
- Italian (thanks to [gmcinalli](https://github.com/gmcinalli))
- Portuguese (Brazil) (thanks to [marcelochaves95](https://github.com/marcelochaves95) and [pedroserigatto](https://github.com/pedroserigatto))
- Norwegian Bokmål (thanks to [rubjo](https://github.com/rubjo))
- 日本語 (thanks to [treastrain](https://github.com/treastrain))
- Portuguese (Portugal) (thanks to [AdamModus](https://github.com/AdamModus))
- Czech (thanks to [mpl75](https://github.com/mpl75))
- Magyar (thanks to [moriczr](https://github.com/moriczr))
- Bulgarian (thanks to [zbrox](https://github.com/zbrox))
- Romanian (thanks to [razluta](https://github.com/razluta))
- Dutch (thanks to [ngohungphuc](https://github.com/ngohungphuc))
- Hrvatski (thanks to [milotype](https://github.com/milotype))
- Danish (thanks to [casperes1996](https://github.com/casperes1996) and [aleksanderbl29](https://github.com/aleksanderbl29))
- Catalan (thanks to [davidalonso](https://github.com/davidalonso))
- Indonesian (thanks to [yooody](https://github.com/yooody))
- Hebrew (thanks to [BadSugar](https://github.com/BadSugar))
- Slovenian (thanks to [zigapovhe](https://github.com/zigapovhe))
- Greek (thanks to [sudoxcess](https://github.com/sudoxcess) and [vaionicle](https://github.com/vaionicle))
- Persian (thanks to [ShawnAlisson](https://github.com/ShawnAlisson))
- Slovenský (thanks to [martinbernat](https://github.com/martinbernat))
- Thai (thanks to [apiphoomchu](https://github.com/apiphoomchu))
- Estonian (thanks to [postylem](https://github.com/postylem))
- Hindi (thanks to [patiljignesh](https://github.com/patiljignesh))
- Finnish (thanks to [eightscrow](https://github.com/eightscrow))
- Bengali (thanks to [adnan29979](https://github.com/adnan29979))
- Tamil (thanks to [sabapathy7](https://github.com/sabapathy7))

You can help by adding a new language or improving the existing translation.

## License

[MIT](LICENSE). The app bundle includes the Stats copyright and license, plus the LevelDB and Snappy notices.
