#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
mkdir -p .build/DownloadedIPAStore
swiftc -module-cache-path .build/DownloadedIPAStore/ModuleCache \
 zLoader/Features/Core/SourceDownloads/DownloadedIPAStore.swift zLoader/Tests/DownloadedIPAStoreTests.swift \
 -o .build/DownloadedIPAStore/tests
.build/DownloadedIPAStore/tests
