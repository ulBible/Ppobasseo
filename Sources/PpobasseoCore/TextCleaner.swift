import Foundation

/// OCR transcript 정리 — 줄 단위 트림, 연속 빈 줄 1개로 축약, 전체 트림.
/// 내용(단어·순서)은 절대 건드리지 않는다 — 실측 CER은 원문 보존이 전제.
public enum TextCleaner {
    public static func clean(_ raw: String) -> String {
        let normalized = raw.replacingOccurrences(of: "\r\n", with: "\n")
                            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        var out: [String] = []
        var blankRun = 0
        for line in lines {
            if line.isEmpty {
                blankRun += 1
                if blankRun == 1 { out.append(line) }
            } else {
                blankRun = 0
                out.append(line)
            }
        }
        return out.joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
