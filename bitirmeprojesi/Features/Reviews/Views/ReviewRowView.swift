//
//  ReviewRowView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

import SwiftUI
import FirebaseFirestore // Timestamp'i Date'e çevirmek için

struct ReviewRowView: View {
    let review: Review

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { // Ana VStack için boşluk
            HStack(alignment: .center, spacing: 12) { // Profil resmi ve bilgiler için
                // Müşteri Profil Resmi
                Group { // AsyncImage veya placeholder için
                    if let imageUrlString = review.customerProfileImageUrl, let url = URL(string: imageUrlString) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .frame(width: 45, height: 45)
                            case .success(let image):
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                            case .failure:
                                defaultProfileImage() // Hata durumunda varsayılan
                            @unknown default:
                                EmptyView()
                            }
                        }
                    } else {
                        defaultProfileImage() // URL yoksa varsayılan
                    }
                }
                .frame(width: 45, height: 45)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.gray.opacity(0.2), lineWidth: 0.5))
                
                VStack(alignment: .leading, spacing: 5) { // İsim ve yıldızlar
                    Text(review.customerName ?? "Müşteri") // customerName nil ise "Müşteri" yaz
                        .font(.headline)
                        .foregroundColor(Color(UIColor.label)) // Sistem rengi
                    
                    HStack(spacing: 2) { // Puan Yıldızları
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= review.rating ? "star.fill" : "star")
                                .font(.callout) // Yıldız boyutu
                                .foregroundColor(.yellow)
                        }
                    }
                }
                Spacer() // Tarihi sağa yaslamak için
                
                Text(review.createdAt.dateValue(), style: .date) // Yorum tarihi
                    .font(.caption)
                    .foregroundColor(Color(UIColor.secondaryLabel)) // Daha yumuşak bir gri
            }
            
            // Yorum metni (varsa)
            if let comment = review.comment, !comment.isEmpty {
                Text(comment)
                    .font(.subheadline)
                    .foregroundColor(Color(UIColor.label).opacity(0.85)) // Biraz daha yumuşak bir siyah/beyaz
                    .lineLimit(nil) // Yorumun tamamını göster, gerekirse çok satır
                    .fixedSize(horizontal: false, vertical: true) // Dikeyde genişlemesine izin ver
                    .padding(.top, 4) // Üstteki HStack'ten biraz boşluk
            }
        }
        .padding() // Kartın iç boşlukları (örn: 12 veya 16)
        .background(Color(UIColor.systemBackground)) // Kartın kendi arka planı (Light/Dark Mode uyumlu)
        .cornerRadius(12) // Kartın köşelerini yuvarlat
        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2) // Hafif bir gölge
    }

    // Varsayılan profil resmi için yardımcı fonksiyon
    @ViewBuilder
    private func defaultProfileImage() -> some View {
        Image(systemName: "person.circle.fill")
            .resizable()
            .scaledToFit()
            .foregroundColor(.gray.opacity(0.7))
    }
}

// MARK: - Preview
struct ReviewRowView_Previews: PreviewProvider {
    static var previews: some View {
        let mockReviewFull = Review(
            id: "review1",
            appointmentId: "appt1",
            plumberId: "plumber123",
            customerId: "customer123",
            customerName: "Ayşe Yılmaz",
            customerProfileImageUrl: nil,
            rating: 5,
            comment: "Harika bir iş çıkardı! Çok hızlı ve profesyoneldi. Kesinlikle tavsiye ederim. Özellikle su kaçağı konusundaki bilgisi etkileyiciydi.",
            createdAt: Timestamp(date: Date().addingTimeInterval(-86400 * 2))
        )

        let mockReviewShort = Review(
            id: "review2",
            appointmentId: "appt2",
            plumberId: "plumber123",
            customerId: "customer456",
            customerName: "Mehmet Öztürk",
            customerProfileImageUrl: "https://via.placeholder.com/100", // Örnek URL
            rating: 3,
            comment: "İdare eder.",
            createdAt: Timestamp(date: Date().addingTimeInterval(-86400 * 5))
        )
        
        let mockReviewNoComment = Review(
            id: "review3",
            appointmentId: "appt3",
            plumberId: "plumber123",
            customerId: "customer789",
            customerName: "Fatma Demir",
            customerProfileImageUrl: nil,
            rating: 4,
            comment: nil,
            createdAt: Timestamp(date: Date().addingTimeInterval(-86400 * 10))
        )

        return ScrollView { // Farklı kartları bir arada görmek için ScrollView
            VStack(spacing: 15) { // Kartlar arasına boşluk
                ReviewRowView(review: mockReviewFull)
                ReviewRowView(review: mockReviewShort)
                ReviewRowView(review: mockReviewNoComment)
            }
            .padding() // ScrollView içeriğine genel padding
        }
        .background(Color.gray.opacity(0.1)) // Arka planı görmek için
        .previewLayout(.sizeThatFits)
    }
}
