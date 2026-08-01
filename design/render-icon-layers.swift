import AppKit

// Liquid Glass 레이어드 아이콘(.icon)용 레이어 PNG 렌더러 — 펜 구도 (2026-07-31 확정).
// 중앙 정렬 점선 선택 사각형 + 텍스트 3줄, 펜이 맨 윗줄을 쓰며 45° 우상향으로
// 경계를 가로지른다("뽑아 + 써(쓰다)" 이중 의미). 파스텔 B(민트-스카이) 팔레트.
//   layer-box.png — 점선 사각형 + 줄 3개 (펜 지나가는 자리는 투명하게 끊음)
//   layer-pen.png — 펜 (촉 슬릿은 투명)
// 배경 그라디언트는 icon.json의 fill이 담당. 사용: swift design/render-icon-layers.swift

let S: CGFloat = 1024
let outDir = "design/AppIcon.icon/Assets"
try! FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

// 중채도 블루-틸 배경 위 흰 글리프 (2026-08-01 사용자 요청 — 첨부 아이콘 톤)
let glyph = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

// ── 공유 지오메트리 ──
// 상하 여백 균등: 구성 bbox = 박스 하단(boxY)~펜 꼬리(boxY+0.464S) → boxY≈0.26S.
// 펜은 두 번째(가운데) 줄을 쓴다 — 줄 3개는 박스 안 0.25/0.50/0.75로 균등 배치.
let boxW = S*0.52, boxH = S*0.36
let boxX = (S - boxW)/2 - S*0.012, boxY = S*0.26
let textX = boxX + boxW*0.15
let rowTop = boxY + boxH*0.75, rowMid = boxY + boxH*0.50, rowBot = boxY + boxH*0.25
let rowMidEnd = CGPoint(x: textX + boxW*0.30, y: rowMid)
// 펜: 촉 끝이 쓰는 중인 가운데 줄 끝에 닿는다
let tip = CGPoint(x: rowMidEnd.x + S*0.030, y: rowMid + S*0.012)
let dd: CGFloat = 0.7071
let nibLen = S*0.125, halfW = S*0.050

func axial(_ t: CGFloat, _ w: CGFloat) -> CGPoint {
    CGPoint(x: tip.x + dd*t - dd*w, y: tip.y + dd*t + dd*w)
}

func renderLayer(_ draw: (CGContext) -> Void) -> Data {
    let img = NSImage(size: NSSize(width: S, height: S))
    img.lockFocus()
    let ctx = NSGraphicsContext.current!.cgContext
    // NOTE: 레이어 캔버스는 구(舊) icns 전체 캔버스보다 ~1.45배 확대 매핑된다(실측) —
    // 보정은 icon.json의 각 레이어 position.scale(0.68)이 담당한다. 두 레이어에
    // 동일 스케일을 줘야 정렬이 유지된다.
    ctx.setStrokeColor(glyph)
    ctx.setFillColor(glyph)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    draw(ctx)
    img.unlockFocus()
    let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
    rep.size = NSSize(width: S, height: S)
    return rep.representation(using: .png, properties: [:])!
}

let boxLayer = renderLayer { ctx in
    // 점선 선택 사각형
    ctx.saveGState()
    ctx.setLineWidth(S*0.028)
    ctx.setLineDash(phase: 0, lengths: [S*0.048, S*0.034])
    ctx.addPath(CGPath(roundedRect: CGRect(x: boxX, y: boxY, width: boxW, height: boxH),
                       cornerWidth: S*0.045, cornerHeight: S*0.045, transform: nil))
    ctx.strokePath()
    ctx.restoreGState()
    // 텍스트 3줄 — 가운데 줄이 '쓰는 중'이라 짧게 끝남 (펜이 이 줄에 정렬)
    ctx.setLineWidth(S*0.036)
    ctx.move(to: CGPoint(x: textX, y: rowTop)); ctx.addLine(to: CGPoint(x: textX + boxW*0.46, y: rowTop)); ctx.strokePath()
    ctx.move(to: CGPoint(x: textX, y: rowMid)); ctx.addLine(to: rowMidEnd); ctx.strokePath()
    ctx.move(to: CGPoint(x: textX, y: rowBot)); ctx.addLine(to: CGPoint(x: textX + boxW*0.52, y: rowBot)); ctx.strokePath()
    // 펜이 지나가는 회랑을 투명하게 끊는다 — 점선과 펜의 분리감
    ctx.setBlendMode(.clear)
    ctx.setLineWidth(halfW*2 + S*0.035)
    ctx.move(to: CGPoint(x: tip.x + dd*S*0.04, y: tip.y + dd*S*0.04))
    ctx.addLine(to: CGPoint(x: tip.x + dd*S*0.42, y: tip.y + dd*S*0.42))
    ctx.strokePath()
    ctx.setBlendMode(.normal)
}

let penLayer = renderLayer { ctx in
    // 촉(삼각형)
    ctx.move(to: tip)
    ctx.addLine(to: axial(nibLen, halfW))
    ctx.addLine(to: axial(nibLen, -halfW))
    ctx.closePath()
    ctx.fillPath()
    // 몸통 — 촉 밑변과 겹치는 라운드 스트로크
    ctx.setLineWidth(halfW*2)
    ctx.move(to: CGPoint(x: tip.x + dd*(nibLen + halfW*0.6), y: tip.y + dd*(nibLen + halfW*0.6)))
    ctx.addLine(to: CGPoint(x: tip.x + dd*(nibLen + S*0.21), y: tip.y + dd*(nibLen + S*0.21)))
    ctx.strokePath()
    // 촉 슬릿 — 투명(배경이 비쳐 보임)
    ctx.setBlendMode(.clear)
    ctx.setLineWidth(S*0.011)
    ctx.move(to: tip)
    ctx.addLine(to: CGPoint(x: tip.x + dd*nibLen*0.5, y: tip.y + dd*nibLen*0.5))
    ctx.strokePath()
    ctx.setBlendMode(.normal)
}

try! boxLayer.write(to: URL(fileURLWithPath: "\(outDir)/layer-box.png"))
try! penLayer.write(to: URL(fileURLWithPath: "\(outDir)/layer-pen.png"))
// 구 레이어 파일 정리
try? FileManager.default.removeItem(atPath: "\(outDir)/layer-lift.png")
print("wrote \(outDir)/layer-box.png, layer-pen.png")
