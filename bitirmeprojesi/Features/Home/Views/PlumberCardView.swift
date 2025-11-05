//
//  PlumberCardView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//

import SwiftUI

struct PlumberCardView: View {
    let plumber: User

    var body: some View {
        HStack(spacing: 15) {
            // Profil Resmi (Placeholder)
            if let imageUrlString = plumber.profileImageUrl, let url = URL(string: imageUrlString) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .empty: // Henüz yüklenmediyse veya URL geçersizse
                                    ProgressView()
                                        .frame(width: 60, height: 60)
                                        .background(Color.gray.opacity(0.1))
                                        .clipShape(Circle())
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill) // .scaledToFill yerine
                                        .frame(width: 60, height: 60)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(Color.gray.opacity(0.2), lineWidth: 1)) // Hafif bir çerçeve
                                case .failure:
                                    // Hata durumunda placeholder göster
                                    Image(systemName: "person.circle.fill")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 60, height: 60) // Placeholder boyutunu resimle aynı yap
                                        .foregroundColor(.gray.opacity(0.5))
                                @unknown default:
                                    EmptyView() // Beklenmedik bir durum için
                                }
                            }
                        } else {
                            // URL yoksa placeholder göster
                            Image(systemName: "person.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 60, height: 60)
                                .foregroundColor(.gray.opacity(0.5))
                        }

            VStack(alignment: .leading, spacing: 4) {
                Text(plumber.fullName)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .lineLimit(1) // Uzun isimler için
                
                // Uzmanlık Alanları (ilk 2-3 tanesini gösterelim)
                if !plumber.expertiseEnumArray.isEmpty { // Sadece uzmanlık varsa göster
                    HStack(spacing: 4) {
                        ForEach(plumber.expertiseEnumArray.prefix(3), id: \.self) { expertise in // id: \.self eklendi
                            Text(expertise.displayName)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(Color.blue) // AppTheme.accentColor
                                .cornerRadius(5)
                        }
                    }
                }

                HStack {
                    Image(systemName: "star.fill").foregroundColor(.yellow)
                    Text(String(format: "%.1f", plumber.averageRating ?? 0.0))
                        .font(.subheadline) // Puanı biraz daha belirgin yapalım
                    if let ratingCount = plumber.ratingCount, ratingCount > 0 { // Sadece yorum varsa göster
                        Text("(\(ratingCount) değerlendirme)")
                            .font(.caption)
                            .foregroundColor(.gray)
                    } else {
                        Text("(Yeni Usta)") // Veya "(Henüz değerlendirme yok)"
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }
            Spacer() // Sağa yaslamak için
            
        }
        .padding() // Kartın iç boşlukları
        .background(Color.white) // Kartın arkaplan rengi
        .cornerRadius(12) // Köşeleri yuvarlatma
        .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 2) // Hafif bir gölge
    }
}

struct PlumberCardView_Previews: PreviewProvider {
    static var previews: some View {
     
        let mockPlumber = User(
            // id: nil, // Opsiyonel
            uid: "pcard1",
            email: "pcard@mail.com",
            fullName: "Deneme Usta Kartı Uzun İsim Denemesi",
            userType: .plumber,
            phoneNumber: "5551234567",
            companyName: "Süper Tesisat Hizmetleri A.Ş.",
            expertise: ["water", "gas", "electricity"],
            serviceRegions: [ServiceRegion.istanbulAsia.rawValue, ServiceRegion.izmir.rawValue], // DÜZELTİLDİ
            bio: "Alanında uzman, hızlı ve güvenilir çözümler.",
            certificateUrl: "http://example.com/cert.pdf",
            averageRating: 4.5,
            ratingCount: 123,
            isApproved: true,
            isAvailable: true
            // defaultAddress: nil
        )
        
        let mockNewPlumber = User(
            uid: "pcard2",
            email: "new@mail.com",
            fullName: "Yeni Usta Mehmet",
            userType: .plumber,
            expertise: ["electricity"],
            serviceRegions: [ServiceRegion.ankara.rawValue],
            averageRating: 0.0, // Veya nil
            ratingCount: 0     // Veya nil
        )

        return Group {
            PlumberCardView(plumber: mockPlumber)
                .padding()
                .previewLayout(.sizeThatFits)
                .previewDisplayName("Deneyimli Usta")

            PlumberCardView(plumber: mockNewPlumber)
                .padding()
                .previewLayout(.sizeThatFits)
                .previewDisplayName("Yeni Usta")
            
            // Farklı bir tema veya modda görmek için (opsiyonel)
            PlumberCardView(plumber: mockPlumber)
                .padding()
                .previewLayout(.sizeThatFits)
                .preferredColorScheme(.dark)
                .previewDisplayName("Deneyimli Usta (Dark)")
        }
    }
}
