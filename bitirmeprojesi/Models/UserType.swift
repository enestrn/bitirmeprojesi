//
//  UserType.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import Foundation

enum UserType: String, Codable, CaseIterable, Identifiable {
    case customer
    case plumber

    var id: String { self.rawValue }

    var displayName: String {
        switch self {
        case .customer:
            return "Müşteri"
        case .plumber:
            return "Tesisatçı"
        }
    }
}
