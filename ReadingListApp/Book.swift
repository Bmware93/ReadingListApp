//
//  Book.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import Foundation

class Book: Identifiable, Equatable {
    let id = UUID()
    var title: String
    var author: String
    var yearPublished: String
    var description: String
    var coverImage: String?
    var status: ReadingStatus?
    
    init(title: String, author: String, yearPublished: String, description: String, coverImage: String? = nil, status: ReadingStatus? = nil) {
        self.title = title
        self.author = author
        self.yearPublished = yearPublished
        self.description = description
        self.coverImage = coverImage
        self.status = status
    }
    static func == (lhs: Book, rhs: Book) -> Bool {
        return lhs.id == rhs.id && lhs.title == rhs.title
    }
}
