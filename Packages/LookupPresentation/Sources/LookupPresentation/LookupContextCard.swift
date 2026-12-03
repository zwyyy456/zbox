import SwiftUI

/// A single context group; the host's outer document owns scrolling and margins.
public struct LookupContextCard<Source: View, Translation: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    private let source: Source
    private let translation: Translation

    public init(@ViewBuilder source: () -> Source, @ViewBuilder translation: () -> Translation) {
        self.source = source(); self.translation = translation()
    }

    public var body: some View {
        VStack(spacing: 0) {
            source.frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 12)
            Rectangle().fill(Color.primary.opacity(0.07)).frame(height: 1 / displayScale)
            translation.frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background { Rectangle().fill(.background).opacity(0.55) }
        }
        .background(Color.primary.opacity(colorScheme == .dark ? 0.04 : 0.035))
        .clipShape(.rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.08), lineWidth: 1 / displayScale) }
    }
}

public struct LookupContextHeader: View {
    let isIncomplete: Bool
    let onCopy: () -> Void
    public init(isIncomplete: Bool, onCopy: @escaping () -> Void) {
        self.isIncomplete = isIncomplete; self.onCopy = onCopy
    }
    public var body: some View {
        HStack(spacing: 6) {
            Text("Original Context", bundle: .module).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            if isIncomplete {
                HStack(spacing: 4) {
                    Circle().frame(width: 4, height: 4).accessibilityHidden(true)
                    Text("May be incomplete", bundle: .module)
                }
                .font(.caption2).foregroundStyle(.secondary)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(Color.primary.opacity(0.045), in: .capsule)
                .help(String(localized: "Only the visible text near the pointer was captured; the sentence may be incomplete.", bundle: .module))
            }
            Spacer(minLength: 4)
            Button(action: onCopy) { Text("Copy", bundle: .module) }
                .font(.caption).buttonStyle(.borderless).foregroundStyle(.secondary)
                .help(String(localized: "Copy Original", bundle: .module))
                .accessibilityLabel(String(localized: "Copy Original", bundle: .module))
        }
    }
}

/// Native language menus share one small control group and wrap at narrow widths.
public struct LookupLanguagePair<Source: View, Target: View>: View {
    @Environment(\.displayScale) private var displayScale
    private let source: Source
    private let target: Target
    public init(@ViewBuilder source: () -> Source, @ViewBuilder target: () -> Target) {
        self.source = source(); self.target = target()
    }
    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                source
                Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.tertiary).accessibilityHidden(true)
                target
            }
            VStack(alignment: .leading, spacing: 4) { source; target }
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(.background, in: .rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.08), lineWidth: 1 / displayScale) }
    }
}

public struct LookupSameTranslationBadge: View {
    public init() {}
    public var body: some View {
        Text("Same as original", bundle: .module).font(.caption2).foregroundStyle(.secondary)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Color.primary.opacity(0.045), in: .rect(cornerRadius: 3))
    }
}
