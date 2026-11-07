#!/bin/sh
# Regenerates the Xcode project from project.yml.
# The sed line downgrades the project format so Xcode 15.x can open it
# (newer XcodeGen emits format 77). Safe to remove once on Xcode 16+.
cd "$(dirname "$0")" && xcodegen generate && \
sed -i '' 's/objectVersion = 77;/objectVersion = 56;/' FistBumpMania.xcodeproj/project.pbxproj
