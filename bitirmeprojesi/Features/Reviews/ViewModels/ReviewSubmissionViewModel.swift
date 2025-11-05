import Foundation
import Combine
import FirebaseFirestore // Timestamp ve FieldValue için

@MainActor
class ReviewSubmissionViewModel: ObservableObject {
    
    // MARK: - Gerekli Bilgiler (View'dan gelecek)
    let appointment: Appointment
    let plumber: User // Değerlendirilen tesisatçı
    let customer: User // Değerlendirmeyi yapan müşteri

    // MARK: - Published Properties (Form Alanları)
    @Published var rating: Int = 0 // 0: henüz puan verilmemiş, 1-5: verilen puan
    @Published var comment: String = ""
    
    // MARK: - State Properties
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var reviewSubmittedSuccessfully = false

    // MARK: - Services
    private let firestoreService: FirestoreService

    init(appointment: Appointment, plumber: User, customer: User, firestoreService: FirestoreService = .shared) {
        self.appointment = appointment
        self.plumber = plumber
        self.customer = customer
        self.firestoreService = firestoreService
        print("ReviewSubmissionViewModel initialized for appointment ID: \(appointment.id ?? "N/A") by \(customer.fullName) for plumber \(plumber.fullName)")
    }

    func submitReview() {
        guard let appointmentId = appointment.id else {
            errorMessage = "Randevu bilgisi bulunamadı."; return
        }
        guard rating > 0 && rating <= 5 else {
            errorMessage = "Lütfen 1 ile 5 arasında bir puan verin."; return
        }

        isLoading = true
        errorMessage = nil
        reviewSubmittedSuccessfully = false

        let newReview = Review(
            appointmentId: appointmentId,
            plumberId: plumber.uid,
            customerId: customer.uid,
            customerName: customer.fullName,
            customerProfileImageUrl: customer.profileImageUrl,
            rating: rating,
            comment: comment.isEmpty ? nil : comment,
            createdAt: Timestamp(date: Date())
        )

        Task {
            do {
                try await firestoreService.submitReview(review: newReview)
                print("Değerlendirme başarıyla gönderildi.")
                
               
                try? await updatePlumberRatingAfterReview(plumberId: plumber.uid)
          

                isLoading = false
                reviewSubmittedSuccessfully = true
            } catch {
                isLoading = false
                errorMessage = "Değerlendirme gönderilirken bir hata oluştu: \(error.localizedDescription)"
                print("HATA (Değerlendirme Gönderme): \(error.localizedDescription)")
            }
        }
    }

    /// Yorum gönderildikten sonra tesisatçının ortalama puanını ve yorum sayısını günceller (Client-Side).
    private func updatePlumberRatingAfterReview(plumberId: String) async throws {
        print("ReviewSubmissionViewModel: Tesisatçı (\(plumberId)) için puan güncellemesi başlatılıyor (Client-Side)...")
        
        // 1. Tesisatçıya ait tüm yorumları çek
        let allReviewsForPlumber = try await firestoreService.fetchReviews(forPlumberId: plumberId)
        
        if allReviewsForPlumber.isEmpty {

            let dataToUpdate: [String: Any] = [
                "averageRating": 0.0,
                "ratingCount": 0,
                "updatedAt": FieldValue.serverTimestamp()
            ]
            try await firestoreService.updateUser(uid: plumberId, data: dataToUpdate)
            print("ReviewSubmissionViewModel: Tesisatçı için hiç yorum bulunamadı (beklenmedik), puan sıfırlandı.")
            // Bildirim gönder
            NotificationCenter.default.post(name: .plumberRatingUpdated, object: nil, userInfo: ["plumberId": plumberId])
            return
        }
        
        // 2. Ortalama puanı ve toplam yorum sayısını hesapla
        let totalRatingSum = allReviewsForPlumber.reduce(0) { $0 + $1.rating }
        let ratingCount = allReviewsForPlumber.count
        let averageRating = ratingCount > 0 ? (Double(totalRatingSum) / Double(ratingCount)) : 0.0
        
        // Ortalama puanı belirli bir ondalık basamağa yuvarlayabiliriz (örn: 1 ondalık)
        let roundedAverageRating = (averageRating * 10).rounded() / 10
        
        print("ReviewSubmissionViewModel: Yeni Ortalama Puan: \(roundedAverageRating), Toplam Yorum: \(ratingCount)")

        // 3. Firestore'daki User dokümanını güncelle
        let dataToUpdate: [String: Any] = [
            "averageRating": roundedAverageRating,
            "ratingCount": ratingCount,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        try await firestoreService.updateUser(uid: plumberId, data: dataToUpdate)
        print("ReviewSubmissionViewModel: Tesisatçı puanı Firestore'da başarıyla güncellendi (Client-Side).")

        // 4. UI'ın güncellenmesi için bildirim yayınla
        NotificationCenter.default.post(name: .plumberRatingUpdated, object: nil, userInfo: ["plumberId": plumberId])
        print("Plumber rating updated notification posted for plumberId: \(plumberId)")
    }
}

