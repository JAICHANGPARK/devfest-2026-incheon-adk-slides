#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
EXPORT_DIR="$ROOT_DIR/exports"
SLIDES_DIR="$EXPORT_DIR/slides"
PDF_PATH="$EXPORT_DIR/devfest-2026-incheon-adk-slides.pdf"
LOG_FILE="$(mktemp -t adk_slide_capture.XXXXXX.log)"

trap 'rm -f "$LOG_FILE"' EXIT

cd "$ROOT_DIR"

echo "1/3 Capturing all 2D & 3D slides via macOS renderer..."
NO_PUB_FLAG=""
if [[ -f "$ROOT_DIR/.dart_tool/package_config.json" ]]; then
  NO_PUB_FLAG="--no-pub"
fi
rm -rf "$HOME/Library/Containers/dev.adklabs.adkDart3dSlides/Data/tmp/adk_slides_capture/deck"
CAPTURE_PIXEL_RATIO="${CAPTURE_PIXEL_RATIO:-2.0}"
env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY NO_PROXY=127.0.0.1,localhost \
  flutter run -d macos $NO_PUB_FLAG \
  --dart-define=CAPTURE_TAG=deck \
  --dart-define="CAPTURE_PIXEL_RATIO=$CAPTURE_PIXEL_RATIO" 2>&1 | tee "$LOG_FILE"

CAPTURE_PATH="$(grep -E 'CAPTURE_DONE ' "$LOG_FILE" | tail -n 1 | sed -E 's/.*CAPTURE_DONE[[:space:]]+//' | tr -d '\r')"
if [[ -z "$CAPTURE_PATH" || ! -d "$CAPTURE_PATH" ]]; then
  echo "ERROR: CAPTURE_DONE output folder not found."
  exit 1
fi

rm -rf "$SLIDES_DIR"
mkdir -p "$SLIDES_DIR"
cp "$CAPTURE_PATH"/*.png "$SLIDES_DIR"/

PNG_COUNT="$(ls -1 "$SLIDES_DIR"/*.png | wc -l | tr -d ' ')"
echo "2/3 Copied $PNG_COUNT slide PNGs to $SLIDES_DIR"

echo "3/3 Building 16:9 widescreen PDF via CoreGraphics..."
swift - "$SLIDES_DIR" "$PDF_PATH" <<'EOF'
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 3 else {
    fputs("Usage: swift script <slides_dir> <pdf_path>\n", stderr)
    exit(1)
}

let slidesDir = URL(fileURLWithPath: args[1], isDirectory: true)
let pdfURL = URL(fileURLWithPath: args[2])

let fm = FileManager.default
let files = try fm.contentsOfDirectory(at: slidesDir, includingPropertiesForKeys: nil)
    .filter {
        $0.pathExtension.lowercased() == "png" &&
            !$0.lastPathComponent.contains("_overview_songdo_map.png")
    }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }

guard !files.isEmpty else {
    fputs("No PNG files found in \(slidesDir.path)\n", stderr)
    exit(1)
}

let qualityEnv = (ProcessInfo.processInfo.environment["PDF_JPEG_QUALITY"] ?? "hybrid")
    .trimmingCharacters(in: .whitespacesAndNewlines)
    .lowercased()
let forcedQuality: Double? = (qualityEnv == "lossless")
    ? nil
    : Double(qualityEnv).flatMap { q in (q >= 0.1 && q <= 1.0) ? q : nil }
let isHybridMode = (qualityEnv != "lossless" && forcedQuality == nil)

func isLossless2DSlide(_ filename: String) -> Bool {
    if filename.contains("_00_what_is_adk_")
        || filename.contains("_02_local_llm_gemma_b2")
        || filename.contains("_06_adk_web_station_b1")
    {
        return true
    }
    if filename.contains("_00_intro_2d_b") && !filename.contains("_00_intro_2d_b8") {
        return true
    }
    return false
}

func makePdfImage(from sourceImage: CGImage, filename: String) -> CGImage {
    let quality: Double?
    if qualityEnv == "lossless" {
        quality = nil
    } else if let forced = forcedQuality {
        quality = forced
    } else {
        quality = isLossless2DSlide(filename) ? nil : 0.92
    }

    guard let quality else {
        // Lossless PNG/CGImage embedding for pure 2D/text/code slides.
        return sourceImage
    }
    let jpegData = NSMutableData()
    guard
        let dest = CGImageDestinationCreateWithData(
            jpegData,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        )
    else {
        return sourceImage
    }
    let options: [CFString: Any] = [
        kCGImageDestinationLossyCompressionQuality: quality,
    ]
    CGImageDestinationAddImage(dest, sourceImage, options as CFDictionary)
    guard
        CGImageDestinationFinalize(dest),
        let provider = CGDataProvider(data: jpegData),
        let compressed = CGImage(
            jpegDataProviderSource: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    else {
        return sourceImage
    }
    return compressed
}

var firstSizeLabel = ""
var mediaBox = CGRect(x: 0, y: 0, width: 1600, height: 900)
guard let pdfContext = CGContext(pdfURL as CFURL, mediaBox: &mediaBox, nil) else {
    fputs("Failed to create PDF context at \(pdfURL.path)\n", stderr)
    exit(1)
}

for url in files {
    guard
        let src = CGImageSourceCreateWithURL(url as CFURL, nil),
        let image = CGImageSourceCreateImageAtIndex(src, 0, nil)
    else {
        fputs("Failed to decode \(url.lastPathComponent)\n", stderr)
        exit(1)
    }
    if firstSizeLabel.isEmpty {
        firstSizeLabel = "\(image.width)x\(image.height)"
    }

    var pageBox = CGRect(x: 0, y: 0, width: 1600, height: 900)
    pdfContext.beginPage(mediaBox: &pageBox)
    pdfContext.interpolationQuality = .high
    pdfContext.draw(makePdfImage(from: image, filename: url.lastPathComponent), in: pageBox)
    pdfContext.endPage()
}

pdfContext.closePDF()
let modeLabel: String
if qualityEnv == "lossless" {
    modeLabel = "lossless"
} else if let forced = forcedQuality {
    modeLabel = String(format: "JPEG %.2f", forced)
} else if isHybridMode {
    modeLabel = "hybrid (2D lossless + 3D JPEG 0.92)"
} else {
    modeLabel = "lossless"
}
print("PDF_OK \(files.count) pages (\(firstSizeLabel), \(modeLabel)) -> \(pdfURL.path)")
EOF

ls -lh "$PDF_PATH"
