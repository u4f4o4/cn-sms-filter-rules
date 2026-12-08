import Foundation

// The app types needed by the upstream matcher and transfer types.
enum FilterType: Equatable {
    case deny, allow, denyLanguage

    var supportsFolders: Bool { self != .allow }
    var isTransferable: Bool { self != .denyLanguage }
}
enum MessageFolder: Equatable { case junk, transaction, promotion }
enum FilterTarget: Equatable { case all, sender, body }
enum FilterMatching: Equatable {
    case contains, exact, regex
    var definesOwnCase: Bool { self == .regex }
}
enum FilterCase: Equatable {
    case caseInsensitive, caseSensitive
    var compareOption: String.CompareOptions { self == .caseInsensitive ? .caseInsensitive : [] }
}
let kMinimumFilterLength = 1
enum Log {
    static func error(_ message: String, error: Error) {
        FileHandle.standardError.write(Data("\(message): \(error)\n".utf8))
    }
}
extension String.StringInterpolation {
    mutating func appendInterpolation(private _: String) {
        appendLiteral("<redacted>")
    }
}

struct Rule: Decodable {
    let id: String
    let level: String
    let category: String
}

struct Ad: Decodable {
    let rule: String
    let body: String
}

struct Normal: Decodable {
    let category: String
    let body: String
}

struct Edge: Decodable {
    let id: String
    let sender: String
    let body: String
    let expected: [String]
}

func data(_ file: String) throws -> Data {
    try Data(contentsOf: URL(fileURLWithPath: file))
}

func read<T: Decodable>(_ file: String) throws -> T {
    try JSONDecoder().decode(T.self, from: data(file))
}

func matches(_ filter: FilterTransferCandidate, body: String, sender: String) -> Bool {
    FilterMatcher.isMatching(text: filter.text, target: filter.filterTarget, matching: filter.filterMatching,
                             filterCase: filter.filterCase, body: body, sender: sender)
}

// Mirrors the upstream community-list passes with a single enabled list and
// the personal/AI stages absent. The matcher and record conversion are upstream code.
func outcome(_ list: [FilterTransferCandidate], body: String, sender: String) -> String {
    for type: FilterType in [.allow, .deny] {
        if let winner = list.first(where: { $0.type == type && matches($0, body: body, sender: sender) }) {
            return type == .allow ? "allow" : winner.denyFolder.exportKey
        }
    }
    return "allow"
}

var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ label: String) {
    guard !condition() else { return }
    failures += 1
    FileHandle.standardError.write(Data("FAIL \(label)\n".utf8))
}

let levels = ["lite", "standard", "strict"]
let junk: [Rule] = try read("rules/junk.json")
let promotions: [Rule] = try read("rules/promotion.json")
let ads: [Ad] = try read("tests/ads.json")
let normal: [Normal] = try read("tests/normal.json")
let edges: [Edge] = try read("tests/edge.json")
let testedRules = Set(ads.map(\.rule))
check(testedRules == Set((junk + promotions).map(\.id)), "each rule has its own positive example")
check(!normal.isEmpty && !edges.isEmpty, "regression sets are populated")

for (index, level) in levels.enumerated() {
    let listFile = "dist/cn-sms-\(level).sfsfilters"
    let payload = try FilterExportPayload(data: data(listFile))
    let filterList = payload.filters.compactMap { FilterTransferCandidate(record: $0) }
    let enabledLevels = levels.prefix(index + 1)
    let activeJunk = junk.filter { enabledLevels.contains($0.level) }
    let activePromotions = promotions.filter { enabledLevels.contains($0.level) }
    let activeRules = activeJunk + activePromotions
    let syntheticSender = "106000000000"

    check(payload.version == 2 && payload.forceClearBeforeImport == nil, "\(level) format and safe import")
    check(payload.locale == "zh-CN", "\(level) locale")
    let homepage = payload.homepage.flatMap { URL(string: $0) }
    check(homepage?.scheme == "https" && homepage?.host == "github.com", "\(level) homepage")
    for (value, maxWidth, field) in [(payload.name, 28, "name"), (payload.author, 25, "author"),
                                     (payload.description, Int.max, "description")] {
        let text = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        // Conservative for these lists: count every non-ASCII character as wide.
        let width = text.reduce(0) { $0 + ($1.isASCII ? 1 : 2) }
        check(width > 0 && width <= maxWidth, "\(level) \(field)")
    }
    check(payload.filters.count == activeRules.count, "\(level) rule count")
    check(filterList.count == payload.filters.count, "\(level) upstream record decoding")
    for (offset, (rule, filter)) in zip(activeRules, filterList).enumerated() {
        let bucket: MessageFolder = offset < activeJunk.count ? .junk : .promotion
        check(filter.isImportable, "\(level) \(rule.id) compiles with Swift Regex")
        check(filter.type == .deny && filter.denyFolder == bucket && filter.filterTarget == .body
              && filter.filterMatching == .regex && payload.filters[offset].caseSensitivity == nil,
              "\(level) \(rule.id) classification, ordering, and record fields")
    }
    for ad in ads {
        guard let offset = activeRules.firstIndex(where: { $0.id == ad.rule }),
              filterList.indices.contains(offset) else {
            check(outcome(filterList, body: ad.body, sender: syntheticSender) == "allow",
                  "\(level) \(ad.rule) is below the required tier")
            continue
        }
        let expected = filterList[offset].denyFolder.exportKey
        check(matches(filterList[offset], body: ad.body, sender: syntheticSender),
              "\(level) \(ad.rule) matches independently")
        check(outcome(filterList, body: ad.body, sender: syntheticSender) == expected,
              "\(level) \(ad.rule) routes to \(expected)")
    }
    for item in normal {
        check(outcome(filterList, body: item.body, sender: syntheticSender) == "allow",
              "\(level) important or ordinary text: \(item.category)")
    }
    for edge in edges {
        check(edge.expected.count == levels.count, "\(edge.id) has one expectation per tier")
        guard edge.expected.indices.contains(index) else { continue }
        check(outcome(filterList, body: edge.body, sender: edge.sender) == edge.expected[index],
              "\(level) \(edge.id)")
    }
    let longNearMiss = String(repeating: "会员专享折扣，积分即将清零。", count: 140)
    check(outcome(filterList, body: longNearMiss, sender: syntheticSender) == "allow", "\(level) long near miss")
    print("\(level): \(filterList.count) records; \(ads.count) ad, \(normal.count) normal, \(edges.count) edge and 1 long near-miss example checked")
}

if failures > 0 {
    print("\(failures) checks failed")
    exit(1)
}
