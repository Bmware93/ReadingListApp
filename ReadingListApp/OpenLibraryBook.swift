//
//  OpenLibraryBook.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 10/4/26.
//

import Foundation

struct SearchResponse: Decodable {
    let numFound: Int
    let docs: [OpenLibraryBook]
}

struct OpenLibraryBook: Decodable, Identifiable, Hashable {
    let key: String
    let title: String
    let authorNames: [String]?
    let firstPublishYear: Int?
    let coverID: Int?
    
    var id: String { key }
    
    enum CodingKeys: String, CodingKey {
        case key
        case title
        case authorNames = "author_name"
        case firstPublishYear = "first_publish_year"
        case coverID = "cover_i"
    }
    
    var authorDisplay: String { authorNames?.first ?? "Unknown Author" }
    var yearDisplay: String { firstPublishYear.map(String.init) ?? "Unknown year" }
    
    func coverURL(size: CoverSize = .medium) -> URL? {
        guard let coverID else { return nil }
        return URL(string: "https://covers.openlibrary.org/b/id/\(coverID)-\(size.rawValue).jpg")
    }
    
}

enum CoverSize: String {
    case small = "S"
    case medium = "M"
    case large = "L"
}
