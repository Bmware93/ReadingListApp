//
//  ReadingStatus.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import Foundation

enum ReadingStatus: String, CaseIterable, Codable {
    case wantToRead
    case reading
    case finished
    
    var menuStatus: String {
        switch self {
        case .wantToRead:
            return "Want to read"
        case .reading:
            return "Reading"
        case .finished:
            return "Finished"
        }
    }
    var icon: String {
        switch self {
        case .wantToRead:
            return "books.vertical"
        case .reading:
            return "book"
        case .finished:
            return "book.closed"
        }
    }
    // Short label for the segmented picker
        var shortName: String {
            switch self {
            case .wantToRead:
                return "Want"
            case .reading:
                return "Reading"
            case .finished:
                return "Done"
            }
        }
    
    // Shown on the reading list when this filter has no books
        var emptyListMessage: String {
            switch self {
            case .wantToRead:
                return "Nothing on your want-to-read list yet"
            case .reading:
                return "You're not reading anything right now"
            case .finished:
                return "No finished books yet"
            }
        }
}
