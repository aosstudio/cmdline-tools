# Build Command-Line Tools

Build on Linux x86-64 in the same digest-pinned Debian 13 `trixie-slim` image as AOSStudio JDK. Install the host tools as root in a clean container.

```sh
apt-get update
apt-get install --yes --no-install-recommends ca-certificates curl git make patch python3 unzip util-linux
git submodule update --init
make build
make verify
```

`make fetch` downloads and checks all inputs separately. The repository's disk-backed `out/` directory holds the source archives, intermediate files, and package. The build uses the pinned AOSStudio JDK and R8 Nightlies, Gradle distribution, and Maven artifacts. The locked tools/base commit's timestamp sets the generated JAR and ZIP entry dates. [Input lock](../locks/inputs.json) · [tools/base commit](https://android.googlesource.com/platform/tools/base/+/602d2ddc2b0098f62a657af26b90b0ac1034a6f6)

The build compiles SDK Manager, AVD Manager, APK Analyzer, Lint, Profgen, Resource Shrinker, and Screenshot from pinned sources. It installs D8, R8, and Retrace from the AOSStudio R8 Release. Screenshot embeds the published CC0 sRGB and Display P3 ICC profiles. Lint retains the upstream spelling dictionaries and API and pluralization data with their notices. The package includes the applicable upstream notices.

The output is `out/dist/aosstudio-cmdline-tools-24.0-x86_64-linux-gnu.zip`. Nightly publishes it under the same filename. The package includes glibc-linked JNA runtime libraries. Install the contents of its `cmdline-tools/` directory at `<sdk>/cmdline-tools/24.0/`. The launchers use `JAVA_HOME` when set and `java` on `PATH` otherwise. The SDK installer supplies the verified repository via `SDK_TEST_BASE_URL`. With no URL configured, the package managers use a local empty repository by default.

Verification extracts the completed package and uses an empty SDK to discover a fixture from a local repository, reject a malformed ZIP, then retry installation and uninstall it. It also checks Lint output, inspects and shrinks APKs, round-trips an ART profile, and tests D8, R8, and Retrace. The Build Tools Release supplies AAPT2 for these fixtures. Screenshot verification checks the launcher usage without connecting a device.

When a dependency's Nightly asset changes, confirm the new asset against its GitHub Release digest and update the input lock before building with it.
