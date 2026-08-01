import AppKit

// 뽑아써 앱 아이콘 — 점선 선택 사각형 안에서 텍스트 3줄이 우상단으로 뽑혀
// 나오는(escape) 모티프. 그린 스퀘어클, 155° 그라데이션.
// iconutil이 요구하는 모든 해상도를 렌더해 바로 Resources/AppIcon.icns를
// 만든다 — 인자 없이 `swift design/render-icon.swift`로 실행.
// 인자를 주면 그 경로에 .icns를 쓴다: swift design/render-icon.swift <out.icns>

func renderIcon(size S: CGFloat) -> NSImage {
    let img = NSImage(size: NSSize(width: S, height: S))
    img.lockFocus()
    let ctx = NSGraphicsContext.current!.cgContext

    // 배경: 스퀘어클(연속 곡률 근사) + 155° 그린 그라데이션
    let inset: CGFloat = S * 0.06                      // 아이콘 세이프 여백
    let bg = CGRect(x: inset, y: inset, width: S - inset*2, height: S - inset*2)
    let corner = bg.width * 0.235                       // Big Sur 스퀘어클 비율
    let bgPath = CGPath(roundedRect: bg, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.saveGState()
    ctx.addPath(bgPath); ctx.clip()
    let cs = CGColorSpaceCreateDeviceRGB()
    let grad = CGGradient(colorsSpace: cs, colors: [
        CGColor(red: 0.502, green: 0.722, blue: 0.792, alpha: 1),  // #80B8CA 블루-틸 밝음
        CGColor(red: 0.278, green: 0.549, blue: 0.639, alpha: 1),  // #478CA3 블루-틸 깊음
    ] as CFArray, locations: [0, 1])!
    // 155°: 좌상단 → 우하단 근처
    ctx.drawLinearGradient(grad, start: CGPoint(x: bg.minX, y: bg.maxY),
                           end: CGPoint(x: bg.maxX, y: bg.minY*1.0 + bg.height*0.05), options: [])
    // 상단 내부 하이라이트
    let hi = CGGradient(colorsSpace: cs, colors: [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.22), CGColor(red: 1, green: 1, blue: 1, alpha: 0)
    ] as CFArray, locations: [0, 0.45])!
    ctx.drawLinearGradient(hi, start: CGPoint(x: bg.midX, y: bg.maxY),
                           end: CGPoint(x: bg.midX, y: bg.midY), options: [])
    ctx.restoreGState()

    // 심볼(흰색, 펜 구도 — render-icon-layers.swift와 동일 지오메트리):
    // 중앙 점선 사각형 + 줄 3개, 펜이 가운데 줄을 쓰며 45° 우상향.
    // 투명 오프스크린에 그린 뒤 합성 — 펜 회랑·촉 슬릿을 .clear로 끊기 위해.
    let glyphColor = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    // 상하 여백 균등 배치 + 펜은 두 번째(가운데) 줄에 정렬 (레이어 스크립트와 동일)
    let boxW = S*0.52, boxH = S*0.36
    let boxX = (S - boxW)/2 - S*0.012, boxY = S*0.26
    let textX = boxX + boxW*0.15
    let rowTop = boxY + boxH*0.75, rowMid = boxY + boxH*0.50, rowBot = boxY + boxH*0.25
    let rowMidEnd = CGPoint(x: textX + boxW*0.30, y: rowMid)
    let tip = CGPoint(x: rowMidEnd.x + S*0.030, y: rowMid + S*0.012)
    let dd: CGFloat = 0.7071
    let nibLen = S*0.125, halfW = S*0.050

    let glyphImg = NSImage(size: NSSize(width: S, height: S))
    glyphImg.lockFocus()
    let g = NSGraphicsContext.current!.cgContext
    g.setStrokeColor(glyphColor)
    g.setFillColor(glyphColor)
    g.setLineCap(.round)
    g.setLineJoin(.round)
    // 점선 사각형
    g.saveGState()
    g.setLineWidth(S*0.028)
    g.setLineDash(phase: 0, lengths: [S*0.048, S*0.034])
    g.addPath(CGPath(roundedRect: CGRect(x: boxX, y: boxY, width: boxW, height: boxH),
                     cornerWidth: S*0.045, cornerHeight: S*0.045, transform: nil))
    g.strokePath()
    g.restoreGState()
    // 텍스트 3줄 — 가운데 줄이 '쓰는 중'
    g.setLineWidth(S*0.036)
    g.move(to: CGPoint(x: textX, y: rowTop)); g.addLine(to: CGPoint(x: textX + boxW*0.46, y: rowTop)); g.strokePath()
    g.move(to: CGPoint(x: textX, y: rowMid)); g.addLine(to: rowMidEnd); g.strokePath()
    g.move(to: CGPoint(x: textX, y: rowBot)); g.addLine(to: CGPoint(x: textX + boxW*0.52, y: rowBot)); g.strokePath()
    // 펜 회랑을 투명하게 끊기
    g.setBlendMode(.clear)
    g.setLineWidth(halfW*2 + S*0.035)
    g.move(to: CGPoint(x: tip.x + dd*S*0.04, y: tip.y + dd*S*0.04))
    g.addLine(to: CGPoint(x: tip.x + dd*S*0.42, y: tip.y + dd*S*0.42))
    g.strokePath()
    g.setBlendMode(.normal)
    // 펜: 촉 삼각형 + 몸통
    g.move(to: tip)
    g.addLine(to: CGPoint(x: tip.x + dd*nibLen - dd*halfW, y: tip.y + dd*nibLen + dd*halfW))
    g.addLine(to: CGPoint(x: tip.x + dd*nibLen + dd*halfW, y: tip.y + dd*nibLen - dd*halfW))
    g.closePath()
    g.fillPath()
    g.setLineWidth(halfW*2)
    g.move(to: CGPoint(x: tip.x + dd*(nibLen + halfW*0.6), y: tip.y + dd*(nibLen + halfW*0.6)))
    g.addLine(to: CGPoint(x: tip.x + dd*(nibLen + S*0.21), y: tip.y + dd*(nibLen + S*0.21)))
    g.strokePath()
    // 촉 슬릿(투명)
    g.setBlendMode(.clear)
    g.setLineWidth(S*0.011)
    g.move(to: tip)
    g.addLine(to: CGPoint(x: tip.x + dd*nibLen*0.5, y: tip.y + dd*nibLen*0.5))
    g.strokePath()
    g.setBlendMode(.normal)
    glyphImg.unlockFocus()

    glyphImg.draw(in: NSRect(x: 0, y: 0, width: S, height: S))

    img.unlockFocus()
    return img
}

func pngData(_ image: NSImage, pixels: Int) -> Data {
    guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else {
        FileHandle.standardError.write("render failed\n".data(using: .utf8)!); exit(1)
    }
    rep.size = NSSize(width: pixels, height: pixels)
    guard let png = rep.representation(using: .png, properties: [:]) else {
        FileHandle.standardError.write("png encode failed\n".data(using: .utf8)!); exit(1)
    }
    return png
}

// iconutil이 요구하는 전 해상도로 .iconset을 채우고 AppIcon.icns로 변환한다.
let fm = FileManager.default
let outIcns = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIcon.icns"
let iconsetDir = NSTemporaryDirectory() + "ppobasseo-appicon-\(UUID().uuidString).iconset"
try! fm.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

let specs: [(Int, String)] = [
    (16, "icon_16x16"), (32, "icon_16x16@2x"),
    (32, "icon_32x32"), (64, "icon_32x32@2x"),
    (128, "icon_128x128"), (256, "icon_128x128@2x"),
    (256, "icon_256x256"), (512, "icon_256x256@2x"),
    (512, "icon_512x512"), (1024, "icon_512x512@2x"),
]
var rendered: [Int: NSImage] = [:]
for (px, name) in specs {
    let image = rendered[px] ?? renderIcon(size: CGFloat(px))
    rendered[px] = image
    let data = pngData(image, pixels: px)
    try! data.write(to: URL(fileURLWithPath: "\(iconsetDir)/\(name).png"))
}

let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconsetDir, "-o", outIcns]
try! task.run()
task.waitUntilExit()
try? fm.removeItem(atPath: iconsetDir)
guard task.terminationStatus == 0 else {
    FileHandle.standardError.write("iconutil failed (status \(task.terminationStatus))\n".data(using: .utf8)!)
    exit(1)
}
print("wrote \(outIcns)")
