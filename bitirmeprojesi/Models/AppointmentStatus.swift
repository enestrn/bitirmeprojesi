//
//  AppointmentStatus.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

// Models/AppointmentStatus.swift
import Foundation

enum AppointmentStatus: String, Codable, CaseIterable, Identifiable {
    case pending = "pending"
    case confirmed = "confirmed"
    case awaitingPayment = "awaiting_payment" // YENİ DURUM
    case inProgress = "in_progress"
    case completed = "completed"
    case cancelledByCustomer = "cancelled_by_customer"
    case cancelledByPlumber = "cancelled_by_plumber"
    case rescheduledPendingCustomer = "rescheduled_pending_customer"
    case rescheduledPendingPlumber = "rescheduled_pending_plumber"

    var id: String { self.rawValue }

    var displayName: String {
        switch self {
        case .pending: return "Tesisatçı tarafından onay bekliyor"
        case .confirmed: return "Tesisatçı tarafından onaylandı (Hizmet Bekleniyor)"
        case .inProgress: return "Devam Ediyor"
        case .awaitingPayment: return "Ödeme Bekleniyor"
        case .completed: return "Tamamlandı ve Ödendi"
        case .cancelledByCustomer: return "Müşteri İptal Etti"
        case .cancelledByPlumber: return "Tesisatçı İptal Etti"
        case .rescheduledPendingCustomer: return "Yeni Zaman (Müşteri Onayı)"
        case .rescheduledPendingPlumber: return "Yeni Zaman (Tesisatçı Onayı)"
        }
    }
}
