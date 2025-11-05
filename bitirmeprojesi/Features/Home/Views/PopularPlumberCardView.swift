//  PopularPlumberCardView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//

import SwiftUI

struct PopularPlumberCardView: View {
    let plumber: User

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            profileImageSection
            plumberInfoSection
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.1), lineWidth: 0.5)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 3, x: 1, y: 2)
    }

    // MARK: - Profil Resmi ve Onay Rozeti
    private var profileImageSection: some View {
        ZStack(alignment: .topTrailing) {
            plumberImageView
                .frame(height: 110)
                .clipped()
                .cornerRadius(12)

            if plumber.isApproved == true {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(.green)
                    .padding(6)
                    .background(Color.white.opacity(0.85))
                    .clipShape(Circle())
                    .offset(x: -8, y: 8)
            }
        }
    }

    // MARK: - Async Profil Resmi veya Placeholder
    private var plumberImageView: some View {
        Group {
            if let imageUrl = plumber.profileImageUrl, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            Color.gray.opacity(0.1)
                            ProgressView()
                        }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        Image(systemName: "person.crop.rectangle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundColor(.gray)
                            .padding()
                    @unknown default:
                        EmptyView()
                    }
                }
            } else {
                Image(systemName: "person.crop.rectangle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundColor(.gray)
                    .padding()
            }
        }
    }

    // MARK: - Usta Bilgileri (Ad, Puan, Uzmanlık)
    private var plumberInfoSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(plumber.fullName)
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
                    .font(.caption)

                Text(String(format: "%.1f", plumber.averageRating ?? 0.0))
                    .font(.footnote)
                    .fontWeight(.medium)

                if let count = plumber.ratingCount, count > 0 {
                    Text("(\(count))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                } else {
                    Text("(Yeni)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            if let first = plumber.expertiseEnumArray.first {
                Text(first.displayName)
                    .font(.caption2)
                    .foregroundColor(.accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.accentColor.opacity(0.12))
                    .cornerRadius(6)
            }
        }
        .padding(10)
    }
}

// MARK: - Preview
struct PopularPlumberCardView_Previews: PreviewProvider {
    static var previews: some View {
        let mockPlumber = User(
            uid: "demo1",
            email: "usta@demo.com",
            fullName: "Ali Usta",
            userType: .plumber,
            profileImageUrl: nil,
            expertise: ["gas"],
            averageRating: 4.7,
            ratingCount: 25,
            isApproved: true
        )

        return PopularPlumberCardView(plumber: mockPlumber)
            .frame(width: 200)
            .padding()
            .previewLayout(.sizeThatFits)
    }
}
