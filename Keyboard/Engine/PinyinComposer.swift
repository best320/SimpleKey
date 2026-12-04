import Foundation

struct Candidate {
    let text: String
    let score: Double
    let pinyin: String
}

/// Turns pinyin letters (26-key) or key taps (14-key) into Chinese candidates.
///
/// The 14-key layout is ambiguous by nature, so the engine enumerates every
/// syllable segmentation allowed by the key sequence, ranks the plausible ones
/// with a small syllable prior, and finally composes words with a unigram model.
final class PinyinComposer {
    private let lexicon = Lexicon.shared
    private var prefixCache: [String: [LexiconEntry]] = [:]

    /// A tiny "everyday words" prior. The unigram frequencies alone can rank
    /// odd homophone combinations (e.g. 不好 vs 你好 for the same 14-key taps),
    /// so the most common everyday phrases get a small fixed boost.
    private static let boostedWords: Set<String> = [
        "你好", "您好", "谢谢", "再见", "请问", "不好意思", "没问题", "可以", "好的",
        "知道", "什么", "为什么", "怎么", "现在", "今天", "明天", "朋友", "手机",
        "电脑", "工作", "中国", "我们", "你们", "他们", "这个", "那个", "一起",
        "时候", "东西", "喜欢", "需要", "觉得", "应该", "可能", "已经", "但是",
        "因为", "所以", "如果", "没有", "不是", "就是", "这样", "一下",
    ]

    private struct Segmentation: Hashable {
        let syllables: [String]
        let partial: Bool
    }

    // MARK: - Public

    func candidates(letters: String) -> [Candidate] {
        let chars = Array(letters.lowercased())
        guard !chars.isEmpty, lexicon.isLoaded else { return [] }
        var segments = segmentLetters(chars)
        segments.sort { weight($0) > weight($1) }
        var best: [String: (score: Double, pinyin: String)] = [:]
        for segment in segments.prefix(120) {
            merge(compose(segment.syllables, partial: segment.partial), into: &best)
        }
        return ranked(best)
    }

    func candidates(keyIndices: [Int]) -> [Candidate] {
        guard !keyIndices.isEmpty, lexicon.isLoaded else { return [] }
        var segments = segmentKeys(keyIndices)
        segments.sort { weight($0) > weight($1) }
        var best: [String: (score: Double, pinyin: String)] = [:]
        for segment in segments.prefix(400) {
            merge(compose(segment.syllables, partial: segment.partial), into: &best)
        }
        return ranked(best)
    }

    // MARK: - Segmentation

    private func segmentLetters(_ chars: [Character]) -> [Segmentation] {
        var output = Set<Segmentation>()
        var nodes = 0
        let count = chars.count

        func walk(_ index: Int, _ done: [String]) {
            nodes += 1
            if nodes > 40000 || output.count > 20000 { return }
            let maxLength = min(6, count - index)
            guard maxLength > 0 else { return }
            for length in 1...maxLength {
                let piece = String(chars[index..<(index + length)])
                if !lexicon.isPrefix(piece) { break }
                if lexicon.isSyllable(piece) {
                    if index + length == count {
                        output.insert(Segmentation(syllables: done + [piece], partial: false))
                    } else {
                        walk(index + length, done + [piece])
                    }
                } else if index + length == count {
                    output.insert(Segmentation(syllables: done + [piece], partial: true))
                }
            }
        }

        walk(0, [])
        return Array(output)
    }

    private func segmentKeys(_ keys: [Int]) -> [Segmentation] {
        var output = Set<Segmentation>()
        var nodes = 0
        let count = keys.count

        func walk(_ index: Int, _ current: String, _ done: [String]) {
            nodes += 1
            if nodes > 400000 || output.count > 20000 { return }
            if index == count {
                if current.isEmpty {
                    output.insert(Segmentation(syllables: done, partial: false))
                } else if lexicon.isSyllable(current) {
                    output.insert(Segmentation(syllables: done + [current], partial: false))
                } else if lexicon.isPrefix(current) {
                    output.insert(Segmentation(syllables: done + [current], partial: true))
                }
                return
            }
            for letter in TwoKeyLayout.letters(at: keys[index]) {
                let next = current + String(letter)
                if lexicon.isSyllable(next) {
                    walk(index + 1, "", done + [next])
                }
                if lexicon.isPrefix(next) {
                    walk(index + 1, next, done)
                }
            }
        }

        walk(0, "", [])
        return Array(output)
    }

    private func weight(_ segmentation: Segmentation) -> Int {
        var total = 0
        for syllable in segmentation.syllables {
            total += lexicon.weight(of: syllable)
        }
        if segmentation.partial { total -= 3 }
        return total
    }

    // MARK: - Composition

    private func compose(_ syllables: [String], partial: Bool) -> [String: (score: Double, pinyin: String)] {
        let count = syllables.count
        guard count > 0 else { return [:] }
        let letters = syllables.reduce(0) { $0 + $1.count }
        let maxChars = max(2, Int((Double(letters) / 2.0).rounded()))

        var beams = [[(text: String, score: Double, pinyin: String)]](repeating: [], count: count + 1)
        beams[0] = [(text: "", score: 0, pinyin: "")]

        for i in 0..<count {
            if beams[i].count > 12 {
                beams[i].sort { $0.score > $1.score }
                beams[i] = Array(beams[i].prefix(12))
            }
            if beams[i].isEmpty { continue }

            let upper = min(i + 3, count - 1)
            if i + 1 > upper { continue }

            for j in (i + 1)...upper {
                let span = syllables[i...j].joined()
                let isPartial = partial && (j == count - 1)
                let rows: [LexiconEntry]
                if isPartial {
                    let prefixLetters = syllables[0..<i].reduce(0) { $0 + $1.count }
                    let allowance = max(1, letters + 2 - prefixLetters)
                    rows = prefixEntries(span, maxPinyin: allowance, maxWord: maxChars)
                } else {
                    rows = lexicon.entries(for: span)
                }
                if rows.isEmpty { continue }
                let top = rows.count > 12 ? Array(rows.prefix(12)) : rows

                for (text, base, typed) in beams[i] {
                    for entry in top {
                        var score = base + log10(Double(entry.freq) + 1) + 0.8 * Double(entry.word.count)
                        if i > 0 { score -= 9.0 }
                        if Self.boostedWords.contains(entry.word) { score += 1.2 }
                        beams[j + 1].append((text: text + entry.word, score: score, pinyin: typed + span))
                    }
                }
            }
        }

        var result: [String: (score: Double, pinyin: String)] = [:]
        for (text, score, pinyin) in beams[count] {
            if text.isEmpty { continue }
            if partial && text.count > maxChars { continue }
            if let old = result[text], old.score >= score { continue }
            result[text] = (score: score, pinyin: pinyin)
        }
        return result
    }

    private func prefixEntries(_ prefix: String, maxPinyin: Int, maxWord: Int) -> [LexiconEntry] {
        let key = "\(prefix)|\(maxPinyin)|\(maxWord)"
        if let cached = prefixCache[key] { return cached }
        let rows = lexicon.prefixEntries(prefix, maxPinyinLength: maxPinyin, maxWordLength: maxWord)
        prefixCache[key] = rows
        return rows
    }

    // MARK: - Helpers

    private func merge(_ source: [String: (score: Double, pinyin: String)],
                       into target: inout [String: (score: Double, pinyin: String)]) {
        for (text, value) in source {
            if let old = target[text], old.score >= value.score { continue }
            target[text] = value
        }
    }

    private func ranked(_ best: [String: (score: Double, pinyin: String)],
                        limit: Int = 30) -> [Candidate] {
        var items = best.map { Candidate(text: $0.key, score: $0.value.score, pinyin: $0.value.pinyin) }
        items.sort { $0.score > $1.score }
        if items.count > limit {
            items.removeLast(items.count - limit)
        }
        return items
    }
}
