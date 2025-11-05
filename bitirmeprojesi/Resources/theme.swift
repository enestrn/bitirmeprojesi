//
//  theme.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import Foundation
// Resources/Theme.swift
import SwiftUI

struct AppTheme {
    // Ana Renkler
    static let primaryColor = Color("PrimaryAppColor")
    static let secondaryColor = Color("SecondaryAppColor")
    static let accentColor = Color.blue // Veya Assets'ten
    
    // Metin Renkleri
    static let textColorPrimary = Color.primary // Sistem varsayılanı (dark/light mode uyumlu)
    static let textColorSecondary = Color.secondary
    
    // Arkaplan Renkleri
    static let backgroundColor = Color(.systemBackground) // Sistem varsayılanı
    static let secondaryBackgroundColor = Color(.secondarySystemBackground)
    
    // Fontlar (Örnek)
    static func regularFont(size: CGFloat = 16) -> Font {
        return .system(size: size, weight: .regular)
    }
    
    static func boldFont(size: CGFloat = 18) -> Font {
        return .system(size: size, weight: .bold)
    }
    
    // Köşe Yarıçapları
    static let cornerRadius: CGFloat = 8.0
    
    // Dolgu (Padding) Değerleri
    static let defaultPadding: CGFloat = 16.0
}

