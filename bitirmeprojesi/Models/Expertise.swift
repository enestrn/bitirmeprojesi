//
//  Expertise.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import Foundation

enum Expertise: String, CaseIterable, Identifiable, Codable {
    case water = "water"
    case gas = "gas"
    case electricity = "electricity"


    var id: String { self.rawValue }

    var displayName: String {
        switch self {
        case .water:
            return "Su Tesisatı"
        case .gas:
            return "Doğalgaz Tesisatı"
        case .electricity:
            return "Elektrik Tesisatı"
        // default: return self.rawValue.capitalized // Diğerleri için otomatik baş harfi büyük
        }
    }
}
