#!/bin/sh
set -eu

apk add --no-cache autoconf automake build-base ca-certificates coreutils curl \
    libtool libx11-dev python3 texinfo unzip util-linux
