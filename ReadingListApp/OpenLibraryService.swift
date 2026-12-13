//
//  OpenLibraryService.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 10/4/26.
//

import Foundation
import Playgrounds

enum OpenLibraryError: Error {
    case invalidURL
    case badResponse(statusCode: Int)
}

struct OpenLibraryService {
    private let baseURL = "https://openlibrary.org"
    private let userAgent = "ReadingListApp/1.0 (bmware.dev@gmail.com)"
    
    func searchBooks(matching query: String, limit: Int = 20) async throws -> [OpenLibraryBook] {
        guard var components = URLComponents(string: "\(baseURL)/search.json") else {
            throw OpenLibraryError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "fields", value: "key,title,author_name,first_publish_year,cover_i"),
            URLQueryItem(name: "limit", value: String(limit))
        ]
        guard let url = components.url else {
            throw OpenLibraryError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw OpenLibraryError.badResponse(statusCode: http.statusCode)
        }
        return try JSONDecoder().decode(SearchResponse.self, from: data).docs
    }
    func fetchWork(key: String) async throws -> OpenLibraryBookDetails {
            // key already looks like "/works/OL468431W"
            guard let url = URL(string: "\(baseURL)\(key).json") else {
                throw OpenLibraryError.invalidURL
            }

            var request = URLRequest(url: url)
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)

            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw OpenLibraryError.badResponse(statusCode: http.statusCode)
            }
            return try JSONDecoder().decode(OpenLibraryBookDetails.self, from: data)
        }
    
}


#Playground {
    let books = try await OpenLibraryService().searchBooks(matching: "the great gatsby", limit: 3)
    let titles = books.map(\.title)
    let authors = books.map(\.authorDisplay)
    
    let gatsby = try await OpenLibraryService().fetchWork(key: "/works/OL468431W")
}
