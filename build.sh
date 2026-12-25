#!/bin/sh
set -e
cd "$(dirname "$0")"
app=build/SSDHealth.app
target=$(uname -m)-apple-macosx13.0
rm -rf build
mkdir -p $app/Contents/MacOS $app/Contents/Resources
cp AppIcon.icns $app/Contents/Resources/
clang -target $target -O2 -Wall -c smart.c -o build/smart.o
swiftc -target $target -O -import-objc-header smart.h main.swift build/smart.o -framework IOKit -o $app/Contents/MacOS/SSDHealth
cat > $app/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SSDHealth</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>local.ssdhealth</string>
<key>CFBundleName</key><string>SSDHealth</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force -s - $app
$app/Contents/MacOS/SSDHealth --check
