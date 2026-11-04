//
//  ReadingListView.swift
//  ReadingListApp
//
//  Created by Benia Morgan-Ware on 10/3/26.
//

import SwiftUI

struct ReadingListView: View {
    @State var selectedTab = "All"
    var pickerOptions: [String] = ["All", "Want", "Reading", "Done"]
    var body: some View {
        NavigationStack {
            VStack {
                Picker("Current Tab", selection: $selectedTab) {
                    ForEach(pickerOptions, id: \.self) { tab in
                        Text(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                
                Spacer()
                
            }
            .navigationTitle("Reading List")
        }
    }
}

#Preview {
    ReadingListView()
}
