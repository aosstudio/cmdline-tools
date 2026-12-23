# Build Command-Line Tools

Build in the pinned Debian 13 `trixie-slim` container on glibc or Alpine 3.24.4 on musl. Install tools as root in a clean container. On Debian, use the following commands.

```sh
apt-get update
apt-get install --yes --no-install-recommends ca-certificates curl git make patch python3 unzip util-linux
git submodule update --init
make build
make verify
```

On Alpine, use `sh scripts/install-alpine-deps.sh` to install the build tools, then run the same Make targets. Native architecture and libc select the locked JDK, verification Build Tools, and archive name on Linux. Run `make package-name` to see the filename for the current host.

`make fetch` downloads and checks all inputs separately. The repository's disk-backed `out/` directory holds the source archives, intermediate files, and package. The build uses the pinned AOSStudio JDK and R8 Nightlies, Gradle distribution, and Maven artifacts. The locked tools/base commit's timestamp sets the generated JAR and ZIP entry dates. [Input lock](../locks/inputs.json) · [tools/base commit](https://android.googlesource.com/platform/tools/base/+/602d2ddc2b0098f62a657af26b90b0ac1034a6f6)

The build compiles SDK Manager, AVD Manager, APK Analyzer, Lint, Profgen, Resource Shrinker, and Screenshot from pinned sources. It installs D8, R8, and Retrace from the AOSStudio R8 Release. Screenshot embeds the published CC0 sRGB and Display P3 ICC profiles. Lint retains the upstream spelling dictionaries and API and pluralization data with their notices. The package includes the applicable upstream notices.

The output is `out/dist/aosstudio-cmdline-tools-24.0-<host-triplet>.zip`. Nightly publishes the same filenames. The glibc package includes the upstream JNA libraries for both architectures. The musl packages rebuild `libjnidispatch` from JNA 5.6.0 and its bundled libffi, then replace the JNA entry for the current architecture. Use `make build BASE_PACKAGE=/path/to/aosstudio-cmdline-tools-24.0-x86_64-linux-gnu.zip` to reuse the Java payload from a Debian build of the same checkout. [JNA source](https://github.com/java-native-access/jna/tree/3d397b88e369f35637355b0b68eee23c670328a6)

## macOS

Use Python 3.13 or later and Xcode command-line tools. Run the same `make build` and `make verify` targets. The macOS packages use upstream JNA 5.7.0 with a universal native library. A single build produces byte-identical ZIPs under the `aarch64-macos` and `x86_64-macos` filenames.

As on Linux, `BASE_PACKAGE` can point to a glibc ZIP from the same checkout to reuse the Java payload. The macOS build replaces only the two JNA JARs in that payload. Verification checks both JNA slices against the macOS 12 deployment baseline and exercises the current architecture by default. Run `make verify VERIFY_HOST=x86_64-macos` to verify with the locked x86-64 JDK and Build Tools. This requires Rosetta on Apple Silicon. The `xcode-27` runner uses Xcode 27.2 and verifies both architectures before publication.

## Windows

Use a Bash environment with GNU Make and `flock`, and native Windows Python 3.13 or later. Build the Debian x86-64 package from the same checkout, then run these commands from the Windows checkout.

```sh
make build PYTHON=python.exe BASE_PACKAGE=/path/to/aosstudio-cmdline-tools-24.0-x86_64-linux-gnu.zip
make verify PYTHON=python.exe
```

Both Windows packages carry the same Java payload, batch launchers and JNA 5.19.1 JARs with x64 and ARM64 DLLs. Verification downloads and checks the locked Windows JDK and Build Tools packages for the current architecture, then uses them to exercise the launchers and AAPT2.

## GitHub builds

In the Build workflow, select the target ABIs or choose **Build all supported targets**. The default selection is Linux x86-64 glibc. All variants reuse the Java payload built on Debian x86-64. Runs on the default branch publish only the selected packages to Nightly.

Run **Release** on `main` with a positive `build_revision` starting at `1`. It checks the Nightly ZIP for every host in the input lock and publishes the same files together under `v<version>-<build_revision>` without rebuilding. Use a new revision if the contents change.

## Installation and verification

Install the contents of the `cmdline-tools/` directory at `<sdk>/cmdline-tools/24.0/`. The launchers use `JAVA_HOME` when set and `java` on `PATH` otherwise. The package managers read host-prefixed XML assets from the AOSStudio SDK repository's `latest` release. The host prefix includes the CPU, OS and, on Linux, the libc variant. Publish the AVD and SDK catalogs before distributing these launchers. The SDK installer can still supply an offline directory through `SDK_TEST_BASE_URL`, which uses standard filenames without a host prefix.

Verification extracts the package, loads its bundled JNA library on the current host, and uses an empty SDK to discover a fixture from a local repository, reject a malformed ZIP, then retry installation and uninstall it. It also checks Lint output, inspects and shrinks APKs, round-trips an ART profile, and tests D8, R8, and Retrace. The Build Tools Release supplies AAPT2 for these fixtures. Screenshot verification checks the launcher usage without connecting a device.
