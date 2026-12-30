/* MostlyText downstream: read-only structure for the editor.
 Copyright (c) 2026 MostlyText contributors.
 Licensed under Apache License v2.0 with Runtime Library Exception.
*/

/// A full-document projection of default CommonMark and the registered GFM
/// extensions. It keeps source coordinates and metadata needed by the editor.
/// It cannot render or mutate a document. No node borrows C memory.
@_spi(MostlyText)
public struct ParsedStructure {
    public let root: Node
    public let references: [ParserReferenceDefinition]?

    public enum Kind: Equatable {
        case document, blockQuote, paragraph, unorderedList, thematicBreak, htmlBlock
        case orderedList(start: Int), listItem(Checkbox?)
        case heading(level: Int, text: String), code(language: String?, body: String)
        case table(columns: Int, rows: Int), tablePart, cell
        case text, inline, lineBreak, literal
        case image(source: String?, title: String?), link(destination: String?, title: String?)
        case otherBlock(String), other
    }

    public final class Node {
        public let kind: Kind
        public let range: SourceRange?
        public let children: [Node]

        public var isBlock: Bool {
            switch kind {
            case .document, .blockQuote, .paragraph, .orderedList, .unorderedList, .listItem, .thematicBreak,
                 .htmlBlock, .heading, .code, .table, .otherBlock:
                return true
            default:
                return false
            }
        }

        init(_ kind: Kind, range: SourceRange?, children: [Node]) {
            self.kind = kind
            // Rows and the synthetic table body only preserve nesting.
            // Source authority belongs to the table, cells and inline nodes.
            self.range = kind == .tablePart ? nil : range
            self.children = children
        }
    }

    public init(parsing source: String) {
        self = MarkupParser.parseStructure(source)
    }

    init(root: Node, references: [ParserReferenceDefinition]) {
        self.root = root
        self.references = references
    }

    /// Use the canonical editable tree for directives and any syntax without
    /// a fast projection. This is also the independent reference for tests.
    public init(_ document: Document) {
        root = Self.convert(document)
        references = document.parserReferenceDefinitions
    }

    private static func convert(_ node: Markup) -> Node {
        Node(kind(of: node), range: node.range, children: node.children.map(convert))
    }

    private static func kind(of node: Markup) -> Kind {
        switch node {
        case is Document: return .document
        case is BlockQuote: return .blockQuote
        case is Paragraph: return .paragraph
        case is UnorderedList: return .unorderedList
        case is ThematicBreak: return .thematicBreak
        case is HTMLBlock: return .htmlBlock
        case let list as OrderedList: return .orderedList(start: Int(list.startIndex))
        case let item as ListItem: return .listItem(item.checkbox)
        case let heading as Heading: return .heading(level: heading.level, text: heading.plainText)
        case let code as CodeBlock: return .code(language: code.language, body: code.code)
        case let table as Table: return .table(columns: table.maxColumnCount, rows: table.body.childCount)
        case is Table.Head, is Table.Body, is Table.Row: return .tablePart
        case is Table.Cell: return .cell
        case is Text: return .text
        case is SoftBreak, is LineBreak: return .lineBreak
        case is InlineCode, is InlineHTML: return .literal
        case let image as Image: return .image(source: image.source, title: image.title)
        case let link as Link: return .link(destination: link.destination, title: link.title)
        case is InlineMarkup: return .inline
        case is BlockMarkup: return .otherBlock(String(describing: type(of: node)))
        default: return .other
        }
    }
}
