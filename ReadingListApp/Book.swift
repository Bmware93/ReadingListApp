//
//  Book.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import Foundation
import SwiftData

@Model
class Book {
    /// Links this saved book back to Open Library, e.g. "/works/OL468431W"
    @Attribute(.unique) var openLibraryKey: String
    var title: String
    var author: String
    var yearPublished: String
    var bookDescription: String
    var coverID: Int?
    var status: ReadingStatus?
    var dateAdded: Date

    init(openLibraryKey: String,
         title: String,
         author: String,
         yearPublished: String,
         bookDescription: String = "",
         coverID: Int? = nil,
         status: ReadingStatus? = nil) {
        self.openLibraryKey = openLibraryKey
        self.title = title
        self.author = author
        self.yearPublished = yearPublished
        self.bookDescription = bookDescription
        self.coverID = coverID
        self.status = status
        self.dateAdded = .now
    }

    /// Creates a saved book from a search result
    convenience init(from result: OpenLibraryBook, description: String = "", status: ReadingStatus) {
        self.init(openLibraryKey: result.key,
                  title: result.title,
                  author: result.authorDisplay,
                  yearPublished: result.yearDisplay,
                  bookDescription: description,
                  coverID: result.coverID,
                  status: status)
    }
}

extension Book {
    /// Turns a saved book back into an OpenLibraryBook so BookDetailView works from both tabs
    var asOpenLibraryBook: OpenLibraryBook {
        OpenLibraryBook(key: openLibraryKey,
                        title: title,
                        authorNames: author.isEmpty ? nil : [author],
                        firstPublishYear: Int(yearPublished),
                        coverID: coverID)
    }
}
