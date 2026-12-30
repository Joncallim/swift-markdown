/* MostlyText downstream: compare the read-only parser with the editable tree.
 Copyright (c) 2026 MostlyText contributors.
 Licensed under Apache License v2.0 with Runtime Library Exception.
*/

import Foundation
@_spi(MostlyText) @testable import Markdown
import Testing

@Suite("Read-only structure")
struct ParsedStructureTests {
    private static let examples = [
        "", "   \n", "heading\n=====\n\n---\n", "# \n# “café” &amp; e\u{301} -- ...",
        "# A *rich* ~~title~~ with `code` and <b>HTML</b> ![alt](pic) [link](url)\n",
        "11. [x] First\n12. [ ] Second\n    - child\n    - [x] checked\n\n> quote  \n> next\n",
        "paragraph\nheader | a | b\n-- | -- | --\nshort | | long | lost\nrow | x\n",
        "| Header |\n| --- |\n", "\n| a | b |\n| :-- | --: |\n| x ||\n| [x][a] | **y** |\n\n[a]: #y",
        "  ~~~~Swift foo\n  e\u{301}\n  ~~~~\n\n    let x = 1\n\n<div>\n[X]\n</div>",
        "> [n]:\n>    /π\n>    \"title\"\n\n[☀︎][n] [N][] ![e\u{301}][N] []() ![](pic \"t\") <https://example.com/>",
        "A \u{0} B\n\n``a ` b`` ~~x~~ <i>a</i> \\\nnext\n",
        "- > ```plain\n  > x\n- y\n", "@Outer {\n@Inner { **hello** }\n}\n",
    ]

    @Test(arguments: ["\n", "\r\n", "\r"])
    func matchesEditableTree(ending: String) throws {
        for example in Self.examples {
            let input = example.replacingOccurrences(of: "\n", with: ending)
            let projected = ParsedStructure(parsing: input)
            let document = Document(parsing: input)
            let expected = ParsedStructure(document)
            var remaining: [(ParsedStructure.Node, ParsedStructure.Node, Markup)] = [
                (projected.root, expected.root, document)
            ]
            while let (actual, reference, markup) = remaining.popLast() {
                #expect(actual.kind == reference.kind)
                #expect(actual.range == reference.range)
                try #require(actual.isBlock == (markup is BlockMarkup))
                try #require(actual.children.count == reference.children.count)
                try #require(markup.childCount == actual.children.count)
                for (index, child) in markup.children.enumerated() {
                    remaining.append((actual.children[index], reference.children[index], child))
                }
            }
            let records = try #require(projected.references)
            let definitions = try #require(document.parserReferenceDefinitions)
            try #require(records.count == definitions.count)
            for (actual, reference) in zip(records, definitions) {
                #expect(actual.identifier == reference.identifier)
                #expect(actual.source.utf8.elementsEqual(reference.source.utf8))
                #expect(actual.useRanges == reference.useRanges)
            }
        }
    }

    @Test func directivesPreserveTheOriginalTreeAndDoNotInventReferences() throws {
        let original = Document(parsing: "@Outer {\n# First\n}\n", options: [.parseBlockDirectives])
        let structure = ParsedStructure(original)
        let directive = try #require(structure.root.children.first)
        #expect(directive.kind == .otherBlock("BlockDirective"))
        #expect(directive.children.first?.kind == .heading(level: 1, text: "First"))
        #expect(structure.references == nil)
    }
}
