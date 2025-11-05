// Features/Home/Views/CategoryButtonView.swift
import SwiftUI

struct CategoryButtonView: View {
    let expertise: Expertise

    /// İlgili kategoriye ait ikon ismini döner (Assets.xcassets içindeki)
    private var imageName: String {
        switch expertise {
        case .water: return "CategoryIcon_Water"
        case .gas: return "CategoryIcon_Gas"
        case .electricity: return "CategoryIcon_Electricity"
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            // PNG ikonu
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80) 

            // Kategori adı
            Text(expertise.displayName)
                .font(.footnote)
                .fontWeight(.medium)
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(minWidth: 100, idealWidth: 110, maxWidth: 120, minHeight: 110, idealHeight: 120, maxHeight: 130)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white) // beyaz arka plan
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Preview
struct CategoryButtonView_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 16) {
            CategoryButtonView(expertise: .water)
            CategoryButtonView(expertise: .gas)
            CategoryButtonView(expertise: .electricity)
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }
}
