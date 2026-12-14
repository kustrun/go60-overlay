import Foundation

/// A small, forgiving devicetree reader: enough to read ZMK keymaps as exported by the MoErgo
/// Layout Editor or written by hand. It understands nodes, labels, properties, `&label { … }`
/// overrides and helper-macro calls like `ZMK_TD_LAYER(name, 1)`. Preprocessor lines are skipped;
/// object-like `#define`s are collected so values such as `LAYER_Magic` can be resolved.
struct DevicetreeNode: Sendable {
    var name: String
    var label: String?
    var properties: [String: String] = [:]
    var children: [DevicetreeNode] = []
    /// Helper-macro invocations found in this node's body: name and raw argument text.
    var macroCalls: [(name: String, arguments: String)] = []

    func stringProperty(_ key: String) -> String? {
        guard let raw = properties[key] else { return nil }
        return raw.trimmingCharacters(in: CharacterSet(charactersIn: "\" \t\n"))
    }

    /// Depth-first list of this node and all descendants.
    var allNodes: [DevicetreeNode] { [self] + children.flatMap(\.allNodes) }
}

enum Devicetree {
    struct Document: Sendable {
        var root: DevicetreeNode
        var defines: [String: String]
    }

    static func parse(_ source: String) -> Document {
        let withoutComments = stripComments(source)
        var defines: [String: String] = [:]
        var body = ""
        var continuation = false
        for line in withoutComments.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if continuation || trimmed.hasPrefix("#") {
                if trimmed.hasPrefix("#define") { collectDefine(trimmed, into: &defines) }
                continuation = trimmed.hasSuffix("\\")
                body += "\n"
                continue
            }
            body += line + "\n"
        }
        var scanner = Scanner(Array(body.unicodeScalars))
        var root = DevicetreeNode(name: "<document>")
        scanner.parseBody(into: &root, untilClosingBrace: false)
        return Document(root: root, defines: defines)
    }

    /// Splits `<&mo>, <&kp>` or `<&kp A &kp B>` into the contents of each `<…>` group.
    static func cellGroups(_ value: String) -> [String] {
        var groups: [String] = []
        var current = ""
        var depth = 0
        for character in value {
            switch character {
            case "<":
                depth += 1
                if depth == 1 { current = ""; continue }
            case ">":
                depth -= 1
                if depth == 0 { groups.append(current); continue }
            default: break
            }
            if depth > 0 { current.append(character) }
        }
        return groups
    }

    /// Splits binding text into tokens, keeping `LG( LS(Z) )`-style expressions together.
    static func tokens(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        var depth = 0
        for character in text {
            if character == "(" { depth += 1 }
            if character == ")" { depth = max(0, depth - 1) }
            if character.isWhitespace && depth == 0 {
                if !current.isEmpty { result.append(current); current = "" }
            } else if !character.isWhitespace {
                current.append(character)
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    // MARK: - Private

    private static func collectDefine(_ line: String, into defines: inout [String: String]) {
        let parts = line.dropFirst("#define".count).trimmingCharacters(in: .whitespaces)
        guard let space = parts.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return }
        let name = String(parts[..<space])
        guard !name.contains("(") else { return }  // function-like macros aren't expanded
        let value = parts[space...].trimmingCharacters(in: .whitespaces)
        if !value.isEmpty, !value.hasSuffix("\\") { defines[name] = value }
    }

    private static func stripComments(_ text: String) -> String {
        var output = String.UnicodeScalarView()
        let scalars = Array(text.unicodeScalars)
        var i = 0
        var inString = false
        while i < scalars.count {
            let c = scalars[i]
            let next = i + 1 < scalars.count ? scalars[i + 1] : " "
            if inString {
                output.append(c)
                if c == "\\", i + 1 < scalars.count { output.append(next); i += 2; continue }
                if c == "\"" { inString = false }
                i += 1
            } else if c == "\"" {
                inString = true
                output.append(c)
                i += 1
            } else if c == "/", next == "*" {
                i += 2
                while i < scalars.count, !(scalars[i] == "*" && i + 1 < scalars.count && scalars[i + 1] == "/") {
                    if scalars[i] == "\n" { output.append("\n") }  // keep line structure
                    i += 1
                }
                i += 2
            } else if c == "/", next == "/" {
                while i < scalars.count, scalars[i] != "\n" { i += 1 }
            } else {
                output.append(c)
                i += 1
            }
        }
        return String(output)
    }

    private struct Scanner {
        let text: [Unicode.Scalar]
        var index = 0

        init(_ text: [Unicode.Scalar]) { self.text = text }

        private var atEnd: Bool { index >= text.count }
        private var current: Unicode.Scalar? { atEnd ? nil : text[index] }

        private mutating func skipWhitespace() {
            while let c = current, CharacterSet.whitespacesAndNewlines.contains(c) { index += 1 }
        }

        private static let wordCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_,.+-@#&/?"))

        private mutating func readWord() -> String {
            var word = String.UnicodeScalarView()
            while let c = current, Self.wordCharacters.contains(c) {
                word.append(c)
                index += 1
            }
            return String(word)
        }

        /// Reads raw text up to (not including) the next top-level `;` or `}`.
        private mutating func readValue() -> String {
            var value = String.UnicodeScalarView()
            var angle = 0, paren = 0
            var inString = false
            while let c = current {
                if inString {
                    if c == "\"" { inString = false }
                } else {
                    switch c {
                    case "\"": inString = true
                    case "<": angle += 1
                    case ">": angle = max(0, angle - 1)
                    case "(": paren += 1
                    case ")": paren = max(0, paren - 1)
                    case ";", "}":
                        if angle == 0 && paren == 0 { return String(value) }
                    default: break
                    }
                }
                value.append(c)
                index += 1
            }
            return String(value)
        }

        private mutating func readBalancedParentheses() -> String {
            var value = String.UnicodeScalarView()
            var depth = 0
            while let c = current {
                index += 1
                if c == "(" { depth += 1; if depth == 1 { continue } }
                if c == ")" { depth -= 1; if depth == 0 { break } }
                value.append(c)
            }
            return String(value)
        }

        private mutating func skipSemicolon() {
            skipWhitespace()
            if current == ";" { index += 1 }
        }

        mutating func parseBody(into node: inout DevicetreeNode, untilClosingBrace: Bool) {
            while true {
                skipWhitespace()
                guard let c = current else { return }
                if c == "}" {
                    index += 1
                    skipSemicolon()
                    if untilClosingBrace { return } else { continue }
                }
                if c == ";" { index += 1; continue }
                if c == "{" {  // anonymous block: parse into this node
                    index += 1
                    parseBody(into: &node, untilClosingBrace: true)
                    continue
                }
                let start = index
                var word = readWord()
                if word.isEmpty { index += 1; continue }  // unknown character: skip it
                skipWhitespace()
                if word.hasPrefix("/"), word.hasSuffix("/"), word.count > 1 {  // /delete-node/, /dts-v1/ …
                    _ = readValue()
                    skipSemicolon()
                    continue
                }
                var label: String?
                if current == ":" {  // label: name { … }
                    index += 1
                    label = word
                    skipWhitespace()
                    word = readWord()
                    skipWhitespace()
                }
                switch current {
                case "{":
                    index += 1
                    var child = DevicetreeNode(name: word, label: label)
                    parseBody(into: &child, untilClosingBrace: true)
                    node.children.append(child)
                case "=":
                    index += 1
                    node.properties[word] = readValue().trimmingCharacters(in: .whitespacesAndNewlines)
                    skipSemicolon()
                case "(":
                    node.macroCalls.append((word, readBalancedParentheses()))
                    skipSemicolon()
                case ";":
                    index += 1
                    node.properties[word] = ""
                default:
                    if index == start { index += 1 }
                }
            }
        }
    }
}
