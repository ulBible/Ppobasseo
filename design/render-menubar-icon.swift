import AppKit

// 메뉴바 템플릿 아이콘 — 앱 아이콘과 같은 심볼(점선 선택 사각형 + 텍스트 3줄,
// 맨 위 줄이 우상단으로 사각형 경계를 넘어 나가는 모티프)의 단순화판을
// 단색(검정, 투명 배경)으로 렌더. macOS가 라이트/다크·강조색에 맞춰 자동 틴트한다.
// 뽑아써는 상태 애니메이션이 없으므로(캡처는 순간 동작) 프레임 세트는 만들지 않는다.
// 사용: swift render-menubar-icon.swift <출력디렉토리>  → menubar-icon.png(18pt)·menubar-icon@2x.png
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Sources/PpobasseoAppKit/Resources"
try! FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func render(scale: CGFloat) -> NSBitmapImageRep {
    let W: CGFloat = 22 * scale, H: CGFloat = 18 * scale   // 메뉴바 관례: 약간 넓은 캔버스
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let S = H                                             // 심볼 기준 치수 = 높이
    ctx.setFillColor(.black)
    ctx.setStrokeColor(.black)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // 앱 아이콘 펜 구도의 단순화판: 점선 사각형 + 한 줄 + 우상단 대각선 펜
    let boxW = S*0.72, boxH = S*0.56
    let boxX = (W - boxW)/2, boxY = S*0.08
    let box = CGRect(x: boxX, y: boxY, width: boxW, height: boxH)
    ctx.saveGState()
    ctx.setLineWidth(S*0.085)
    ctx.setLineDash(phase: 0, lengths: [S*0.15, S*0.11])
    ctx.addPath(CGPath(roundedRect: box, cornerWidth: S*0.10, cornerHeight: S*0.10, transform: nil))
    ctx.strokePath()
    ctx.restoreGState()

    // 박스 안 한 줄 (이 크기에서는 한 줄이 최대 밀도)
    let textX = boxX + boxW*0.18
    ctx.setLineWidth(S*0.10)
    ctx.move(to: CGPoint(x: textX, y: boxY + boxH*0.46))
    ctx.addLine(to: CGPoint(x: textX + boxW*0.42, y: boxY + boxH*0.46))
    ctx.strokePath()

    // 펜 — 촉(삼각형) + 짧은 몸통, 45° 우상향으로 박스 우상단을 가로지름
    let dd: CGFloat = 0.7071
    // 촉을 줄 끝에 정렬 (앱 아이콘과 동일한 '쓰는 중' 스토리)
    let tip = CGPoint(x: textX + boxW*0.48, y: boxY + boxH*0.50)
    let nibLen = S*0.26, halfW = S*0.105
    ctx.move(to: tip)
    ctx.addLine(to: CGPoint(x: tip.x + dd*nibLen - dd*halfW, y: tip.y + dd*nibLen + dd*halfW))
    ctx.addLine(to: CGPoint(x: tip.x + dd*nibLen + dd*halfW, y: tip.y + dd*nibLen - dd*halfW))
    ctx.closePath()
    ctx.fillPath()
    ctx.setLineWidth(halfW*2)
    ctx.move(to: CGPoint(x: tip.x + dd*(nibLen + halfW*0.6), y: tip.y + dd*(nibLen + halfW*0.6)))
    ctx.addLine(to: CGPoint(x: tip.x + dd*(nibLen + S*0.30), y: tip.y + dd*(nibLen + S*0.30)))
    ctx.strokePath()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

for (scale, suffix) in [(CGFloat(1), ""), (CGFloat(2), "@2x")] {
    let rep = render(scale: scale)
    try! rep.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "\(outDir)/menubar-icon\(suffix).png"))
    print("wrote \(outDir)/menubar-icon\(suffix).png")
}
