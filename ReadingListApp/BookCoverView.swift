//
//  BookCoverView.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 12/12/26.
//

import SwiftUI

struct BookCoverView: View {
    let url: URL?
    var width: CGFloat = 60

    // Book covers are roughly 2:3 (width:height)
    private var height: CGFloat { width * 1.5 }

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        placeholder
                    default:
                        ZStack {
                            Rectangle()
                                .fill(.quaternary)
                            ProgressView()
                        }
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: width * 0.06))
        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
        // Covers are decorative. The title and author are already read aloud
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        ZStack {
            Rectangle()
                .fill(.quaternary)
            Image(systemName: "book.closed")
                .font(.system(size: width * 0.4))
                .foregroundStyle(.secondary)
        }
    }
}

#Preview("With Cover") {
    HStack(spacing: 20) {
        BookCoverView(url: URL(string: "https://covers.openlibrary.org/b/id/10590366-M.jpg"), width: 100)
    }
    .padding()
}

#Preview("No Cover") {
    HStack(spacing: 20) {
        BookCoverView(url: nil, width: 100)
    }
    .padding()
}
