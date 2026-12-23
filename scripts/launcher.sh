#!/bin/sh
set -eu

tools_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
java=java
if [ -n "${JAVA_HOME:-}" ]; then
    java="$JAVA_HOME/bin/java"
fi

case "${0##*/}" in
    sdkmanager|avdmanager)
        if [ -n "${SDK_TEST_BASE_URL:-}" ]; then
            SDK_TEST_BASE_URL=${SDK_TEST_BASE_URL%/}/
        else
            case "$(uname -sm)" in
                "Darwin arm64") host=aarch64-macos ;;
                "Darwin x86_64") host=x86_64-macos ;;
                "Linux x86_64"|"Linux aarch64")
                    if getconf GNU_LIBC_VERSION 2>&1 | grep -q '^glibc '; then
                        libc=gnu
                    elif ldd --version 2>&1 | grep -qi musl; then
                        libc=musl
                    else
                        echo "Unsupported Linux libc" >&2
                        exit 1
                    fi
                    host="$(uname -m)-linux-$libc"
                    ;;
                *) echo "Unsupported SDK host" >&2; exit 1 ;;
            esac
            SDK_TEST_BASE_URL="https://github.com/aosstudio/sdk/releases/download/latest/$host-"
        fi
        export SDK_TEST_BASE_URL
        if [ "${0##*/}" = sdkmanager ]; then
            set -- -Dcom.android.sdklib.toolsdir="$tools_dir" -cp "$tools_dir/lib/shared/*" \
                com.android.sdklib.tool.sdkmanager.SdkManagerCli "$@"
        else
            set -- -Dcom.android.sdkmanager.toolsdir="$tools_dir" -cp "$tools_dir/lib/shared/*" \
                com.android.sdklib.tool.AvdManagerCli "$@"
        fi
        ;;
    apkanalyzer)
        set -- -Dcom.android.sdklib.toolsdir="$tools_dir" -cp "$tools_dir/lib/shared/*:$tools_dir/lib/analysis/*" \
            com.android.tools.apk.analyzer.ApkAnalyzerCli "$@"
        ;;
    lint)
        set -- -Djava.awt.headless=true -cp "$tools_dir/lib/shared/*:$tools_dir/lib/analysis/*:$tools_dir/lib/lint/*" \
            com.android.tools.lint.Main "$@"
        ;;
    profgen)
        set -- -cp "$tools_dir/lib/shared/*:$tools_dir/lib/analysis/*" com.android.tools.profgen.cli.MainKt "$@"
        ;;
    resourceshrinker)
        common="$tools_dir/lib/shared/common-@LIBRARY_VERSION@.jar"
        sdk_common="$tools_dir/lib/analysis/sdk-common-@LIBRARY_VERSION@.jar"
        set -- -Dcom.android.sdklib.toolsdir="$tools_dir" \
            -cp "$common:$sdk_common:$tools_dir/lib/shrinker/*:$tools_dir/r8/lib/*:$tools_dir/r8/lib/r8-runtime/*" \
            com.android.build.shrinker.ResourceShrinkerCli "$@"
        ;;
    screenshot2)
        set -- -Dcom.android.sdklib.toolsdir="$tools_dir" -cp "$tools_dir/lib/shared/*:$tools_dir/lib/analysis/*" \
            com.android.screenshot.Screenshot "$@"
        ;;
    d8|r8|retrace)
        exec "$tools_dir/r8/bin/${0##*/}" "$@"
        ;;
    *)
        printf 'Unknown command: %s\n' "${0##*/}" >&2
        exit 2
        ;;
esac

exec "$java" "$@"
