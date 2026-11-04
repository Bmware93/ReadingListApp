//
//  Book.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import Foundation
import SwiftData

@Model
class Book: Identifiable, Equatable {
    var id = UUID()
    var title: String
    var author: String
    var yearPublished: String
    var bookDescription: String
    var coverImage: String?
    var status: ReadingStatus?
    var isSaved: Bool = false
    
    init(title: String, author: String, yearPublished: String, bookDescription: String, coverImage: String? = nil, status: ReadingStatus? = nil) {
        self.title = title
        self.author = author
        self.yearPublished = yearPublished
        self.bookDescription = bookDescription
        self.coverImage = coverImage
        self.status = status
    }
    static func == (lhs: Book, rhs: Book) -> Bool {
        return lhs.id == rhs.id && lhs.title == rhs.title
    }
}
