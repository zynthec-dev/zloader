#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
out=.build/AnisetteRecoveryTests
mkdir -p "$out"
printf '%s\n' 'enum Constants { static let defaultAccountRepairMessage = "Repair required" }' > "$out/Constants.swift"
swiftc -swift-version 6 -module-cache-path "$out/ModuleCache" \
    -emit-library -emit-module -module-name SideSign \
    Dependencies/SideSign/Sources/Models/Errors.swift "$out/Constants.swift" \
    -o "$out/libSideSign.dylib" -emit-module-path "$out/SideSign.swiftmodule"
swiftc -swift-version 6 -module-cache-path "$out/ModuleCache" -I "$out" -L "$out" -lSideSign \
    -Xlinker -rpath -Xlinker "$PWD/$out" \
    zLoader/Features/Core/Auth/OnDeviceAnisetteRecovery.swift \
    zLoader/Tests/OnDeviceAnisetteRecoveryTests.swift -o "$out/tests"
"$out/tests"
