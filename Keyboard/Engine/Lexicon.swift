import Foundation

/// One dictionary word and its (relative) frequency.
struct LexiconEntry {
    let word: String
    let freq: Int
}

/// Loads `lexicon.txt` and answers pinyin queries.
///
/// File format:
///   #syllables<TAB>a,ai,an,...
///   #weights<TAB>a:5,ai:4,...
///   pinyin<TAB>word<TAB>freq
final class Lexicon {
    static let shared = Lexicon()

    private(set) var syllables: Set<String> = []
    private(set) var prefixes: Set<String> = []
    private(set) var weights: [String: Int] = [:]
    private(set) var isLoaded = false
    private(set) var wordCount = 0

    private var map: [String: [LexiconEntry]] = [:]
    private var sortedKeys: [String] = []
    private let lock = NSLock()

    private init() {}

    func loadIfNeeded() {
        guard !isLoaded else { return }
        guard let url = Bundle.main.url(forResource: "lexicon", withExtension: "txt") else { return }
        load(from: url)
    }

    /// Loads a lexicon file from an explicit location (also used by tests).
    func load(from url: URL) {
        lock.lock()
        defer { lock.unlock() }
        guard !isLoaded else { return }

        guard let data = try? Data(contentsOf: url),
              let content = String(data: data, encoding: .utf8) else {
            isLoaded = true
            return
        }

        let lines = content.split(separator: "\n", omittingEmptySubsequences: true)
        guard !lines.isEmpty else { return }

        var index = 0
        if lines[index].hasPrefix("#syllables\t") {
            let raw = lines[index].dropFirst("#syllables\t".count)
            syllables = Set(raw.split(separator: ",").map { String($0) })
            index += 1
        }
        if index < lines.count, lines[index].hasPrefix("#weights\t") {
            let raw = lines[index].dropFirst("#weights\t".count)
            for pair in raw.split(separator: ",") {
                let kv = pair.split(separator: ":")
                if kv.count == 2, let v = Int(kv[1]) {
                    weights[String(kv[0])] = v
                }
            }
            index += 1
        }

        map.reserveCapacity(lines.count - index)
        var total = 0
        for line in lines[index...] {
            let parts = line.split(separator: "\t")
            guard parts.count == 3, let freq = Int(parts[2]) else { continue }
            let key = String(parts[0])
            map[key, default: []].append(LexiconEntry(word: String(parts[1]), freq: freq))
            total += 1
        }

        var sortedMap = [String: [LexiconEntry]](minimumCapacity: map.count)
        for (key, list) in map {
            sortedMap[key] = list.sorted { $0.freq > $1.freq }
        }
        map = sortedMap
        sortedKeys = map.keys.sorted()

        for syllable in syllables {
            var prefix = ""
            for ch in syllable {
                prefix.append(ch)
                prefixes.insert(prefix)
            }
        }
        wordCount = total
        isLoaded = true
    }

    func isSyllable(_ text: String) -> Bool {
        syllables.contains(text)
    }

    func isPrefix(_ text: String) -> Bool {
        prefixes.contains(text)
    }

    func weight(of syllable: String) -> Int {
        weights[syllable] ?? 0
    }

    func entries(for pinyin: String) -> [LexiconEntry] {
        map[pinyin] ?? []
    }

    /// All words whose pinyin starts with `prefix`, keeping short and common
    /// words only. Results are sorted by frequency, best first.
    func prefixEntries(_ prefix: String, maxPinyinLength: Int, maxWordLength: Int) -> [LexiconEntry] {
        var low = 0
        var high = sortedKeys.count
        while low < high {
            let mid = (low + high) / 2
            if sortedKeys[mid] < prefix {
                low = mid + 1
            } else {
                high = mid
            }
        }

        var result: [LexiconEntry] = []
        var cursor = low
        var scanned = 0
        while cursor < sortedKeys.count {
            let key = sortedKeys[cursor]
            if !key.hasPrefix(prefix) { break }
            if key.count <= maxPinyinLength, let list = map[key] {
                for entry in list where entry.word.count <= maxWordLength {
                    result.append(entry)
                }
            }
            scanned += 1
            if scanned >= 240 || result.count >= 2400 { break }
            cursor += 1
        }

        result.sort { $0.freq > $1.freq }
        if result.count > 40 {
            result.removeLast(result.count - 40)
        }
        return result
    }
}
