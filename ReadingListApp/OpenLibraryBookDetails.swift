//
//  OpenLibraryBookDetails.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 12/11/26.
//

import Foundation

struct OpenLibraryBookDetails: Decodable {
    let description: String?

    enum CodingKeys: String, CodingKey {
        case description
    }

    private struct TextValue: Decodable {
        let value: String
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // The description can be a plain string OR an object, so try both
        if let text = try? container.decode(String.self, forKey: .description) {
            description = Self.clean(text)
        } else if let object = try? container.decode(TextValue.self, forKey: .description) {
            description = Self.clean(object.value)
        } else {
            description = nil
        }
    }

    // Removes the extra formatting Open Library adds to descriptions:
    // "---" dividers followed by edition lists, markdown links, source references, and escape characters
    static func clean(_ raw: String) -> String {
        // Open Library uses Windows-style line breaks
        var text = raw.replacingOccurrences(of: "\r\n", with: "\n")

        // Cut everything after a line that's only dashes ("---", "----------")
        // That's where "Also contained in:" / "Contains" link lists start
        if let divider = text.range(of: #"(?m)^\s*-{3,}\s*$"#, options: .regularExpression) {
            text = String(text[..<divider.lowerBound])
        }

        // Remove source references like " ([source][1])"
        text = text.replacingOccurrences(of: #"\s*\(\[source\]\[\d+\]\)"#, with: "", options: .regularExpression)

        // Remove reference lines like "[1]: https://..."
        text = text.replacingOccurrences(of: #"(?m)^\s*\[\d+\]:.*$"#, with: "", options: .regularExpression)

        // Turn markdown links "[Title](https://...)" into just "Title"
        text = text.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#, with: "$1", options: .regularExpression)

        // Remove markdown escape backslashes, e.g. "\--" becomes "--"
        text = text.replacingOccurrences(of: #"\\([\\\[\]\-*_])"#, with: "$1", options: .regularExpression)

        // Collapse 3+ line breaks down to a single blank line
        text = text.replacingOccurrences(of: #"\n{3,}"#, with: "\n\n", options: .regularExpression)

        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
