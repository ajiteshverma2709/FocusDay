#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_BUNDLE="$ROOT_DIR/FocusDay.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"
ICONSET_DIR="$ROOT_DIR/AppIcon.iconset"
ICON_SOURCE="$ROOT_DIR/FocusDayIconSource.jpg"

rm -rf "$APP_BUNDLE" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$ICONSET_DIR"

cp "$ROOT_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# Convert user-provided FocusDay artwork into a crisp transparent-corner macOS .icns
swift - <<'EOF' "$ICON_SOURCE" "$ICONSET_DIR"
import AppKit

let srcPath = CommandLine.arguments[1]
let outDir = CommandLine.arguments[2]

guard let srcImage = NSImage(contentsOfFile: srcPath) else {
    fatalError("Failed to load icon source at \(srcPath)")
}

let sizes: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png")
]

func renderIcon(px: Int) -> Data? {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(x: 0, y: 0, width: s, height: s)
    let cardRect = rect.insetBy(dx: s * 0.08, dy: s * 0.08)
    let clipPath = NSBezierPath(roundedRect: cardRect, xRadius: s * 0.22, yRadius: s * 0.22)
    clipPath.addClip()

    // Crop inner artwork slightly to remove outer white border of the source JPEG
    let imgSize = srcImage.size
    let cropMarginX = imgSize.width * 0.115
    let cropMarginY = imgSize.height * 0.115
    let srcRect = NSRect(
        x: cropMarginX,
        y: cropMarginY,
        width: imgSize.width - cropMarginX * 2,
        height: imgSize.height - cropMarginY * 2
    )
    srcImage.draw(in: cardRect, from: srcRect, operation: .sourceOver, fraction: 1.0)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for (px, filename) in sizes {
    if let data = renderIcon(px: px) {
        try? data.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(filename))
    }
}
EOF

iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR"

swiftc \
  -O \
  -target arm64-apple-macosx13.0 \
  -framework SwiftUI \
  -framework AppKit \
  -framework Foundation \
  -framework AVFoundation \
  "$ROOT_DIR/Sources/Models.swift" \
  "$ROOT_DIR/Sources/AmbientAudioEngine.swift" \
  "$ROOT_DIR/Sources/BackgroundView.swift" \
  "$ROOT_DIR/Sources/FocusViewModel.swift" \
  "$ROOT_DIR/Sources/FlipClockView.swift" \
  "$ROOT_DIR/Sources/ContentView.swift" \
  "$ROOT_DIR/Sources/FocusDayApp.swift" \
  -o "$MACOS_DIR/FocusDay"

codesign --force --deep --sign - "$APP_BUNDLE"
echo "Built: $APP_BUNDLE"
