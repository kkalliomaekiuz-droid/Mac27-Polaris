# Mac27 Polaris (Beta)

Graphics acceleration for AMD Polaris cards on macOS 27.2 "Golden Gate", installed with NullMoth's Liberator.

![macOS 27.2 desktop with Liquid Glass on an RX 570](screenshot.jpg)

Not made by or affiliated with NullMoth, Apple or AMD.

## What it does
- Takes the Metal, OpenGL and video drivers from your own macOS 26 Tahoe and adapts them for macOS 27
- Downloads the matching Kernel Debug Kit (KDK), checks Apple's signature and rebuilds the AMD kexts
- Correct colors: 8 bit output, turns HDR off at login
- Liquid Glass without flicker

This project contains no complete Apple drivers. They are taken from your own Tahoe.

## Requirements
- macOS 27.2 (26B123), installed with NullMoth's Liberator
- macOS 26 Tahoe on the same Mac. Tested: 26.7.5 (25G450). Other versions should work but are untested, please report your results.
- AMD Polaris card, RX 460 to RX 590. Tested: RX 570 only.
- About 8 GB of free space and an internet connection for the KDK

## Install
1. Make a backup and make sure you can still start Tahoe.
2. Download `Mac27.Polaris.dmg` from **Releases** and drag the app to Applications.
3. Open it in Tahoe, choose your macOS 27 volume and click **Install**.
4. Start macOS 27.

If macOS blocks the app: System Settings > Privacy & Security > Open Anyway.

If you also use MacOS 27 fixes, use the same version of both apps.

To update, open the new version in Tahoe and click **Install** again.

## Undo
Start Tahoe, open the app, choose the volume and click **Reset**. Replaced files are renamed, not deleted.

## Warning
Use at your own risk. macOS 27 may show a black screen. If that happens, start Tahoe and use **Reset**.
Do not update macOS 27, the patches only fit 27.2 (26B123).

## Build it yourself
Needs Apple's Command Line Tools. Run `bash source/bauen.sh`, the app appears next to `source`.
The source of the small helper programs is in `source/programme`. Comments are in German.

## License
Free for private use. You may make private copies and change them, but you may not publish the project or changed versions of it again. See [LICENSE.md](LICENSE.md) for the details.
