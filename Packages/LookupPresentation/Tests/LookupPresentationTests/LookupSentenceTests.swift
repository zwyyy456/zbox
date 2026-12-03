import Testing
@testable import LookupPresentation
struct LookupSentenceTests {
    @Test func tokenizationPreservesTextAndPunctuation() {
        let text = "CISA’s guidance bluntly recommended: “Do not use SMS.”"
        let segments = LookupSentenceTokenizer.segments(from: text)
        #expect(segments.map { ($0.word ?? "") + $0.text }.joined() == text)
        #expect(segments.contains { $0.word == "bluntly" })
    }
}
