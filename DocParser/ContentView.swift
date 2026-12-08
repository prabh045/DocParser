//
//  ContentView.swift
//  DocParser
//
//  Created by Prabhdeep Singh on 15/09/26.
//

import SwiftUI

struct ContentView: View {
    @State private var secret = "Wait for it..."
    
    var body: some View {
        VStack {
            ScrollView([.horizontal, .vertical]) {
                Text(secret)
                    .font(.system(.body, design: .monospaced))
                    .multilineTextAlignment(.leading)
                    .fixedSize()
                    .textSelection(.enabled)
            }
            .padding()
        }
        .task({
            let output = try? await DocParser.parseData()
            self.secret = output ?? "Secret is Not Available"
        })
        .padding()
    }
}

#Preview {
    ContentView()
}
