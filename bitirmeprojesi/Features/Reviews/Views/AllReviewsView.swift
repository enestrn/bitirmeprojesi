//
//  AllReviewsView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

// Features/Reviews/Views/AllReviewsView.swift
import SwiftUI
import FirebaseCore
import FirebaseFirestore

struct AllReviewsView: View {
    let plumberName: String
    let reviews: [Review]

    var body: some View {
        ZStack {
            Image("BackgroundPattern")
                .resizable()
                .scaledToFill()
                .opacity(0.13)
                .ignoresSafeArea()

            if reviews.isEmpty {
                VStack {
                    Spacer()
                    Image(systemName: "text.bubble.fill") // Daha uygun bir ikon
                        .font(.system(size: 50))
                        .foregroundColor(.gray.opacity(0.7))
                        .padding(.bottom, 10)
                    Text("Bu tesisatçı için henüz değerlendirme yapılmamış.")
                        .font(.headline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(reviews) { review in
                        ReviewRowView(review: review)
                            .padding(.horizontal, 12)
                            .listRowInsets(EdgeInsets(top: 8, leading: 24, bottom: 8, trailing: 24))
                            .listRowSeparator(.hidden) // Satırlar arasındaki çizgiyi gizle
                            .listRowBackground(Color.clear) // List satırının arka planını şeffaf yap ki kartın kendi gölgesi görünsün
                    }
                }
                .listStyle(.plain) //
                .scrollContentBackground(.hidden) // Ana arka planın görünmesi için
            }
        }
        .navigationTitle("\(plumberName) - Yorumlar")
        .navigationBarTitleDisplayMode(.inline)
    }
}


struct AllReviewsView_Previews: PreviewProvider {
    static var previews: some View {
        let date1 = Date(timeIntervalSinceNow: -86400 * 2)
        let date2 = Date(timeIntervalSinceNow: -86400 * 1)
        let date3 = Date()
        
        let mockReviewsList: [Review] = [
            Review(id: "1", appointmentId: "a1", plumberId: "p1", customerId: "c1", customerName: "Ayşe Yılmaz", customerProfileImageUrl: nil, rating: 5, comment: "Çok iyi çalıştı. Herkese tavsiye ederim. Hızlı ve temiz çalıştı, problemimi kısa sürede çözdü.", createdAt: Timestamp(date: date1)),
            Review(id: "2", appointmentId: "a2", plumberId: "p1", customerId: "c2", customerName: "Mehmet Kaya", customerProfileImageUrl: "https://via.placeholder.com/100", rating: 2, comment: "Pek memnun kalmadım, sorunum tam olarak çözülmedi.", createdAt: Timestamp(date: date2)),
            Review(id: "3", appointmentId: "a3", plumberId: "p1", customerId: "c3", customerName: "Zeynep Demir", customerProfileImageUrl: nil, rating: 4, comment: "İyi bir usta, işini biliyor.", createdAt: Timestamp(date: date3)),
            Review(id: "4", appointmentId: "a4", plumberId: "p1", customerId: "c4", customerName: "Ali Veli", customerProfileImageUrl: nil, rating: 1, comment: "Berbat.", createdAt: Timestamp(date: date1)),
            Review(id: "5", appointmentId: "a5", plumberId: "p1", customerId: "c5", customerName: "Ayfer Can", customerProfileImageUrl: nil, rating: 5, comment: "Mükemmel!", createdAt: Timestamp(date: date2))
        ]
        
        let emptyReviewsList: [Review] = []

        return Group {
            NavigationView {
                AllReviewsView(plumberName: "trn tesisat", reviews: mockReviewsList)
            }
            .previewDisplayName("Yorumlar Var")

            NavigationView {
                AllReviewsView(plumberName: "Yeni Usta", reviews: emptyReviewsList)
            }
            .previewDisplayName("Yorum Yok")
        }
    }
}
