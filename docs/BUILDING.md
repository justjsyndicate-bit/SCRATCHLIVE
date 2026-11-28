# Building SCRATCHLIVE on macOS Ventura

The project includes a Swift Package Manager manifest, but some Command Line Tools installations (including reports involving CLT 14.3.1) make SwiftPM's XCTest discovery fail with:

```
xcrun: error: unable to lookup item 'PlatformPath'
```

This can happen even when `xcrun --show-sdk-path` returns a valid SDK directory. It is a toolchain/SDK metadata issue, not proof of a source-code failure. Apple documents that the standalone Command Line Tools package includes the macOS SDK and Swift toolchain; full Xcode is not required for direct command-line compilation.

## Recommended first attempt

From the repository root:

```sh
bash Scripts/build-local.sh
```

The script invokes `swiftc` directly against the installed macOS SDK and builds an Intel executable at:

```
build/scratchlive
```

Run it with:

```sh
./build/scratchlive
```

## If direct compilation fails

Copy the complete compiler output. Do not delete or reinstall developer tools yet.

## SwiftPM build

Once the SDK metadata issue is resolved, the normal package commands are:

```sh
swift build -c release
swift test
```

If full Xcode is already installed, select its developer directory (adjust the app name if different):

```sh
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
```

Do not run that command unless `/Applications/Xcode.app` actually exists. Xcode 15.2 is listed by Apple as supporting macOS Ventura 13.5 or later, while Xcode 15.3 requires Sonoma. Do not install an incompatible Xcode version on Ventura.
