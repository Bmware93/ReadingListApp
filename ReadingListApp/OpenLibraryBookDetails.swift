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
            description = text
        } else if let object = try? container.decode(TextValue.self, forKey: .description) {
            description = object.value
        } else {
            description = nil
        }
    }
}
