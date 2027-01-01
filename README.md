# System Bridge macOS battery patch

This branch contains a source patch for [System Bridge 5.36.0](https://github.com/timmo001/system-bridge/tree/4a1c86c9076ba252f08d571ac79ff2caa108be60). It uses Apple's IOKit power source API for the internal battery on macOS with cgo. It reports charge level, charging state, mains power and available time estimates. It does not change charging behaviour. Unavailable readings remain null.

Start with a clean checkout of the linked commit. From that checkout, apply the patch and run the tests on macOS with Xcode and the upstream Go toolchain.

```sh
git apply --index /path/to/battery.patch
CGO_ENABLED=1 go test -count=1 -v ./data/module/battery
```

Follow the upstream build instructions for the rest of the application. Check compatibility before using another release. This branch publishes no binaries or GitHub Actions workflows.

System Bridge and this patch are distributed under the [Apache License 2.0](LICENSE).

## mac2 telemetry

For Apple Silicon, apply `mac2.patch` alone to the same clean release. It includes the battery changes above. It reads battery voltage and power, system load in watts, CPU and GPU cluster temperatures, GPU utilisation, shared memory in use, the console lock flag and online displays. Some readings depend on undocumented IOKit properties. The hottest valid cluster sensor is used. A display with no known refresh rate leaves that field unset.

```sh
git apply --index /path/to/mac2.patch
CGO_ENABLED=1 go test -count=1 -v ./data/module/battery ./data/module/macmetrics ./data/module/displays
```

An optional external sampler can supply CPU and GPU power in watts and GPU frequency in MHz. Set `SYSTEM_BRIDGE_POWER_SAMPLE` to a trusted local JSON file with numeric fields `timestamp` (Unix seconds), `cpu_w`, `gpu_w` and `gpu_mhz`. Replace the file atomically. The reader rejects samples over 45 seconds old. Upstream estimates per-core power by distributing package power according to utilisation. Keep System Bridge unprivileged. This branch does not install a sampler.
