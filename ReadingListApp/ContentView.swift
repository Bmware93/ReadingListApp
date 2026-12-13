import SwiftUI
import SwiftData
import Playgrounds

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Search", systemImage: "magnifyingglass") {
                SearchView()
            }
            Tab("My List", systemImage: "books.vertical") {
                ReadingListView()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Book.self, inMemory: true)
}

#Playground {
    let json = """
    {
      "numFound": 2,
      "docs": [
        { "key": "/works/OL82563W", "title": "Harry Potter and the Chamber of Secrets",
          "author_name": ["J. K. Rowling"], "first_publish_year": 1998, "cover_i": 8234423 },
        { "key": "/works/OL123W", "title": "Mystery Book" }
      ]
    }
    """
    let response = try JSONDecoder().decode(SearchResponse.self, from: Data(json.utf8))
    let first = response.docs[0]
    let second = response.docs[1]
}


