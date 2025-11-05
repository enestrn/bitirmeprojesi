//
//  ServiceRegion.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 4.06.2025.
//

import Foundation

enum ServiceRegion: String, CaseIterable, Identifiable, Codable, Hashable { // Hashable eklendi
    case istanbulEurope = "istanbul_europe"
    case istanbulAsia = "istanbul_asia"
    case ankara = "ankara"
    case izmir = "izmir"

    var id: String { self.rawValue }

    var displayName: String {
        switch self {
        case .istanbulEurope: return "İstanbul (Avrupa Yakası)"
        case .istanbulAsia:   return "İstanbul (Anadolu Yakası)"
        case .ankara:         return "Ankara"
        case .izmir:          return "İzmir"
        }
    }
}
