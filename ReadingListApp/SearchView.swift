//
//  SearchView.swift
//  MyApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI

struct SearchView: View {
    @State private var searchText = ""
    @State var books: [Book] = [
        Book(title: "Harry Potter and the Chamber Of Secrets", author: "J.K Rowling", yearPublished: "1998", description: "Harry investigates mysterious whispers and attacks that leave students magically petrified after a warning about the opening of the Chamber of Secrets.", coverImage: "harryPotter"),
        Book(title: "James and the Giant Peach", author: "Roald Dahl", yearPublished: "2025", description: "An orphaned boy named James escapes his cruel aunts using a magical, oversized flying peach and his new insect friends.", coverImage: "jamesAndTheGiantPeach"),
        Book(title: "River Sing Me Home", author: "Eleanor Shearer", yearPublished: "2023", description: "Protagonist Rachel flees the Providence plantation in Barbados when she learns that freedom is conditional—instead of true liberation, the law forces freed slaves into six more years of unpaid \"apprenticeship\" labor.", coverImage: "riverSingMeHome"),
        Book(title: "The God of the Woods", author: "Liz Moore", yearPublished: "2024", description: "Early morning, August 1975: a camp counselor discovers an empty bunk. Its occupant, Barbara Van Laar, has gone missing. Barbara isn’t just any thirteen-year-old: she’s the daughter of the family that owns the summer camp and employs most of the region’s residents. And this isn’t the first time a Van Laar child has disappeared. Barbara’s older brother similarly vanished fourteen years ago, never to be found.", coverImage: "theGodOfTheWoods"),
        Book(title: "The Great Gatsby", author: "F. Scott Fitzgerald", yearPublished: "1925", description: "Nick befriends his lavishly wealthy neighbor, Jay Gatsby, who throws extravagant parties in a desperate bid to win back his former love, Daisy Buchanan, now married to the arrogant, old-money Tom Buchanan.", coverImage: "theGreatGasby"),
        Book(title: "Yellow Face", author: "R.F. Kuang", yearPublished: "2023", description: "Yellowface is a critically acclaimed, satirical psychological thriller novel written by R.F. Kuang and first published on May 16, 2023. The book explores themes of racism, cultural appropriation, social media cancel culture, and the cutthroat nature of the modern publishing industry.", coverImage: "yellowFace")
    ]
    var searchResults: [Book] {
        if searchText.isEmpty {
            return books
        } else {
            return books.filter{$0.title.contains(searchText)}
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    ForEach(searchResults) { book in
                        NavigationLink {
                            BookDetailView(book: book)
                        } label: {
                            BookListRowView(book: book)
                        }
                        .foregroundStyle(.primary)
                        
                        if book != books.last {
                            Divider()
                        }
                        
                    }
                }
            }
            .navigationTitle("Search")
            .searchable(text: $searchText, prompt: "Search for a book")
        }
    }
}

#Preview {
    SearchView()
}
