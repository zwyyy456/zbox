import SwiftUI

public struct LookupSentenceSegment: Identifiable, Equatable {
    public let id: Int
    public let word: String?
    public let text: String
}

public enum LookupSentenceTokenizer {
    public static func segments(from sentence: String) -> [LookupSentenceSegment] {
        guard sentence.isEmpty == false else { return [] }

        var segments: [LookupSentenceSegment] = []
        var nextID = 0
        var pendingWord: (id: Int, text: String, endIndex: String.Index)?
        let fullRange = sentence.startIndex..<sentence.endIndex

        sentence.enumerateSubstrings(
            in: fullRange,
            options: [.byWords, .substringNotRequired]
        ) { _, wordRange, _, _ in
            if let pendingWord {
                segments.append(
                    LookupSentenceSegment(
                        id: pendingWord.id,
                        word: pendingWord.text,
                        text: String(sentence[pendingWord.endIndex..<wordRange.lowerBound])
                    )
                )
            } else if sentence.startIndex < wordRange.lowerBound {
                segments.append(
                    LookupSentenceSegment(
                        id: nextID,
                        word: nil,
                        text: String(sentence[sentence.startIndex..<wordRange.lowerBound])
                    )
                )
                nextID += 1
            }
            pendingWord = (
                id: nextID,
                text: String(sentence[wordRange]),
                endIndex: wordRange.upperBound
            )
            nextID += 1
        }

        if let pendingWord {
            segments.append(
                LookupSentenceSegment(
                    id: pendingWord.id,
                    word: pendingWord.text,
                    text: String(sentence[pendingWord.endIndex..<sentence.endIndex])
                )
            )
        } else {
            segments.append(
                LookupSentenceSegment(
                    id: nextID,
                    word: nil,
                    text: sentence
                )
            )
        }

        return segments
    }
}

public struct LookupSentenceFlowLayout: Layout {
    private let lineSpacing: CGFloat

    public init(lineSpacing: CGFloat = 3) {
        self.lineSpacing = lineSpacing
    }

    public func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let availableWidth = max(proposal.width ?? 600, 1)
        let lines = makeLines(subviews: subviews, availableWidth: availableWidth)
        let height = lines.reduce(CGFloat.zero) { partial, line in
            partial + line.height
        } + lineSpacing * CGFloat(max(lines.count - 1, 0))
        let measuredWidth = lines.map(\.width).max() ?? 0
        return CGSize(
            width: proposal.width ?? measuredWidth,
            height: height
        )
    }

    public func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let lines = makeLines(subviews: subviews, availableWidth: max(bounds.width, 1))
        var y = bounds.minY
        for line in lines {
            var x = bounds.minX
            let baseline = y + line.ascent
            for item in line.items {
                item.view.place(
                    at: CGPoint(
                        x: x,
                        y: baseline - item.firstTextBaseline
                    ),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(item.size)
                )
                x += item.size.width
            }
            y += line.height + lineSpacing
        }
    }

    private func makeLines(subviews: Subviews, availableWidth: CGFloat) -> [Line] {
        var lines: [Line] = []
        var current = Line()

        for subview in subviews {
            let item = makeLineItem(subview)
            if current.items.isEmpty == false,
               current.width + item.size.width > availableWidth {
                lines.append(current)
                current = Line()
            }
            current.append(item)
        }
        if current.items.isEmpty == false {
            lines.append(current)
        }
        return lines
    }

    private struct Line {
        var items: [LineItem] = []
        var width: CGFloat = 0
        var ascent: CGFloat = 0
        var descent: CGFloat = 0

        var height: CGFloat {
            ascent + descent
        }

        mutating func append(_ item: LineItem) {
            items.append(item)
            width += item.size.width
            ascent = max(ascent, item.ascent)
            descent = max(descent, item.descent)
        }
    }

    private struct LineItem {
        let view: LayoutSubviews.Element
        let size: CGSize
        let firstTextBaseline: CGFloat
        let ascent: CGFloat
        let descent: CGFloat
    }

    private func makeLineItem(_ subview: LayoutSubviews.Element) -> LineItem {
        let size = subview.sizeThatFits(.unspecified)
        let measuredBaseline = subview.dimensions(in: .unspecified)[.firstTextBaseline]
        let firstTextBaseline = measuredBaseline.isFinite
            ? min(max(measuredBaseline, 0), size.height)
            : size.height / 2
        return LineItem(
            view: subview,
            size: size,
            firstTextBaseline: firstTextBaseline,
            ascent: firstTextBaseline,
            descent: max(size.height - firstTextBaseline, 0)
        )
    }
}

public struct LookupSentenceView: View {
    let sentence: String
    let selectedWord: String?
    let onSelectWord: (String) -> Void
    public init(sentence: String, selectedWord: String?, onSelectWord: @escaping (String) -> Void) {
        self.sentence = sentence; self.selectedWord = selectedWord; self.onSelectWord = onSelectWord
    }

    public var body: some View {
        LookupSentenceFlowLayout {
            ForEach(LookupSentenceTokenizer.segments(from: sentence)) { segment in
                if let word = segment.word {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        LookupSentenceWordButton(
                            word: word,
                            isSelected: selectedWord.map { word.compare($0, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame } ?? false,
                            onSelect: onSelectWord
                        )
                        if segment.text.isEmpty == false {
                            Text(segment.text)
                                .font(.body)
                                .fixedSize()
                        }
                    }
                } else {
                    Text(segment.text)
                        .font(.body)
                        .fixedSize()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ui.contextual-lookup.sentence")
    }
}

private struct LookupSentenceWordButton: View {
    let word: String
    let isSelected: Bool
    let onSelect: (String) -> Void

    @State private var isHovering = false

    public var body: some View {
        Button {
            onSelect(word)
        } label: {
            Text(word)
                .font(.body)
                .foregroundStyle(isSelected ? Color.accentColor : .primary)
                .background(backgroundColor, in: .rect(cornerRadius: 2))

        }
        .buttonStyle(.plain)
#if os(iOS)
        .frame(minHeight: 44)
#endif
        .accessibilityLabel(String(localized: "Look up \(word)", bundle: .module))
        .accessibilityValue(isSelected ? String(localized: "Selected", bundle: .module) : "")
#if os(macOS)
        .onHover { isHovering = $0 }
#endif
    }

    private var backgroundColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.14)
        }
        if isHovering {
            return Color.primary.opacity(0.08)
        }
        return .clear
    }
}
