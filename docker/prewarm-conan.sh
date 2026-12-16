#!/bin/sh
# Build the first-party recipes and the full Conan closure used by tpl, tobus and
# smlq_sfw into the one cache home of the combined toolchain image.
set -eu

SMLQ=/tmp/prewarm/smlq_sfw

for profile in gcc-15 clang-22-libstdcxx clang-22-libcxx; do
    tpl_profile=/tmp/prewarm/tpl/conan/profiles/$profile
    tobus_profile=/tmp/prewarm/tobus/conan/profiles/$profile
    smlq_profile="$SMLQ/conan/profiles/$profile"

    for build_type in Debug Release; do
        conan create /tmp/prewarm/tpl \
            -pr:a="$tpl_profile" -s build_type="$build_type" --build=missing
        conan create /tmp/prewarm/tobus \
            -pr:a="$tobus_profile" -s build_type="$build_type" --build=missing
    done

    # The smlq profiles pin tdlib/*:build_type=Release, so one package per toolchain
    # serves both its debug and release presets.
    conan create "$SMLQ/conan/recipes/tdlib" \
        -pr:a="$smlq_profile" -s build_type=Release --build=missing

    for build_type in Debug Release; do
        conan install "$SMLQ/conan/conanfile.py" \
            --lockfile="$SMLQ/conan/conan.lock" --lockfile-partial \
            -pr:a="$smlq_profile" -s build_type="$build_type" \
            --output-folder="/tmp/prewarm/output/$profile-$build_type" \
            --build=missing
    done
done
