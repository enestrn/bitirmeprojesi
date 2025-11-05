//
//  SectionView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//
import SwiftUI

struct SectionView<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content // Content'i bir closure olarak alır

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { // Spacing'i ayarla
            Text(title)
                .font(.title2) // Başlık boyutunu biraz küçülttüm, isteğe bağlı
                .fontWeight(.bold)
                .padding(.bottom, 5) // Başlık altına biraz boşluk
            content
        }
    }
}

struct SectionView_Previews: PreviewProvider {
    static var previews: some View {
        SectionView(title: "Örnek Başlık") {
            Text("Burası section içeriği.")
            Text("Birden fazla View olabilir.")
        }
        .padding()
    }
}
