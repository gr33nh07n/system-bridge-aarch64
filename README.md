# System Bridge macOS battery patch

This branch contains a source patch for [System Bridge 5.36.0](https://github.com/timmo001/system-bridge/tree/4a1c86c9076ba252f08d571ac79ff2caa108be60). It uses Apple's IOKit power source API for the internal battery on macOS with cgo. It reports charge level, charging state, mains power and available time estimates. It does not change charging behaviour. Unavailable readings remain null.

Start with a clean checkout of the linked commit. From that checkout, apply the patch and run the tests on macOS with Xcode and the upstream Go toolchain.

```sh
git apply --index /path/to/battery.patch
CGO_ENABLED=1 go test -count=1 -v ./data/module/battery
```

Follow the upstream build instructions for the rest of the application. Check compatibility before using another release. This branch publishes no binaries or GitHub Actions workflows.

System Bridge and this patch are distributed under the [Apache License 2.0](LICENSE).
