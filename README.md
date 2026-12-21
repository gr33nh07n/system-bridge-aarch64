# System Bridge

![System Bridge](.github/assets/banner.png)

A bridge for your systems.

This fork builds Debian 13 ARM64 packages from stable
[System Bridge releases](https://github.com/timmo001/system-bridge/releases).
The original ARM64 package was tested on a Raspberry Pi 4.

- `arm64` is the stable branch. GitHub Actions checks for updates at 05:23,
  11:23, 17:23 and 23:23 UTC. GitHub can delay scheduled runs.
- A read-only job builds the proposed merge on an ARM64 runner. It checks
  connector compatibility and runs the version command from the packaged binary.
- A separate job verifies the package, checksums and release references before
  it publishes the [Debian package and SHA256SUMS](https://github.com/gr33nh07n/system-bridge-aarch64/releases).
  Merge conflicts and failed checks stop automatic publication.
- `upstream-dev` is a manually synchronised reference for upstream development.
  It does not supply the stable packages.

> [!NOTE]
> Contributions welcome!
> Feel free to submit a PR if you have any changes, fixes or improvements.

## Features

- Supports Linux and Windows. [macOS builds](https://system-bridge.timmo.dev/install/macos) are experimental.
- Access your system information via data modules and the API/WebSocket server.
- Control your system via the API/WebSocket server.
- Integrated with [Home Assistant](https://www.home-assistant.io/integrations/system_bridge),
  with a [dashboard](https://system-bridge.timmo.dev/using/home-assistant#dashboard)
  you can install from the Marketplace
- Optional [Omarchy bar plugin](https://system-bridge.timmo.dev/using/omarchy)
- An [Android app](https://system-bridge.timmo.dev/using/android),
  from F-Droid or each release, with notifications, quick settings tiles and
  sharing

## Installation

[Install System Bridge](https://system-bridge.timmo.dev/install) and any
[optional dependencies](https://system-bridge.timmo.dev/install/optional-dependencies)
for the features you use.

- [Start System Bridge](https://system-bridge.timmo.dev/running)
- [Desktop controls and the system tray](https://system-bridge.timmo.dev/using/desktop)
- [File locations for settings, keys and logs](https://system-bridge.timmo.dev/running/configuration#file-locations)

## Development Setup

See [Building and running](https://system-bridge.timmo.dev/developing/building)
for setup with mise and pitchfork, and [Checks](https://system-bridge.timmo.dev/developing/checks)
for tests and linting.

## Packages

### [Connector](connector/python)

Allows other applications to connect to the backend. For example, in the
[Home Assistant](https://www.home-assistant.io/integrations/system_bridge)
integration.
