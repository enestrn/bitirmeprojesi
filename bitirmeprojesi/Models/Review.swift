//
//  Review.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

// Models/Review.swift
import Foundation
import FirebaseFirestore


struct Review: Codable, Identifiable {
    @DocumentID var id: String? // Firestore'dan otomatik gelen ID

    let appointmentId: String     // Hangi randevu için yapıldığı
    let plumberId: String         // Değerlendirilen tesisatçının UID'si
    let customerId: String        // Değerlendirmeyi yapan müşterinin UID'si
    
    let customerName: String      // Değerlendirmeyi yapan müşterinin adı (Denormalizasyon)
    let customerProfileImageUrl: String? // Müşterinin profil resmi (Denormalizasyon)
    
    var rating: Int               // 1-5 arası puan
    var comment: String?          // Müşterinin yorumu (opsiyonel)
    
    let createdAt: Timestamp      // Değerlendirmenin yapılma zamanı

    // Temel init metodu
    init(id: String? = nil,
         appointmentId: String,
         plumberId: String,
         customerId: String,
         customerName: String,
         customerProfileImageUrl: String? = nil,
         rating: Int,
         comment: String? = nil,
         createdAt: Timestamp = Timestamp(date: Date())) {
        
        self.id = id
        self.appointmentId = appointmentId
        self.plumberId = plumberId
        self.customerId = customerId
        self.customerName = customerName
        self.customerProfileImageUrl = customerProfileImageUrl
        self.rating = rating
        self.comment = comment
        self.createdAt = createdAt
    }
}
