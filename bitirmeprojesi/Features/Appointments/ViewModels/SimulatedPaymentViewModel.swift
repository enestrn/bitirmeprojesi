//
//  SimulatedPaymentViewModel.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

// Features/Appointments/ViewModels/SimulatedPaymentViewModel.swift
import Foundation
import Combine
import FirebaseFirestore // FieldValue ve Timestamp için

@MainActor
class SimulatedPaymentViewModel: ObservableObject {
    
    // MARK: - Gerekli Bilgiler
    let appointment: Appointment // Ödeme yapılacak randevu
    // Müşteri bilgisine (UID) Firestore'a yazarken ihtiyacımız olabilir,
    // ama Appointment objesinde customerId zaten var.
    // SessionManager'ı doğrudan burada kullanmak yerine,
    // gerekli bilgileri (örn: customerId) init'te alabiliriz.
    // Şimdilik SessionManager'ı almıyoruz, appointment.customerId'yi kullanacağız.

    // MARK: - Published Properties (Form Alanları - Sadece UI İçin)
    @Published var cardNumber: String = ""
    @Published var expiryDate: String = "" // AY/YIL formatında
    @Published var cvv: String = ""
    
    @Published var jobCompletionConfirmed: Bool = false // "İş başarıyla tamamlandı" onayı

    // MARK: - State Properties
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var paymentSuccessful = false // Bu, sheet'in kapanmasını tetikleyebilir

    // MARK: - Services
    private let firestoreService: FirestoreService

    init(appointment: Appointment, firestoreService: FirestoreService = .shared) {
        self.appointment = appointment
        self.firestoreService = firestoreService
        print("SimulatedPaymentViewModel initialized for appointment ID: \(appointment.id ?? "N/A")")
    }

    func processSimulatedPayment() {
        guard let appointmentId = appointment.id else {
            errorMessage = "Randevu bilgisi bulunamadı."; return
        }
        
        // Basit kart numarası doğrulaması (sadece dolu mu diye)
        // Gerçek bir uygulamada daha kapsamlı format doğrulamaları gerekir.
        if cardNumber.trimmingCharacters(in: .whitespacesAndNewlines).count < 16 { // Örnek
            errorMessage = "Lütfen geçerli bir kart numarası girin."; return
        }
        if expiryDate.trimmingCharacters(in: .whitespacesAndNewlines).count < 4 { // Örnek (MMYY)
            errorMessage = "Lütfen geçerli bir son kullanma tarihi girin (AYYIL)."; return
        }
        if cvv.trimmingCharacters(in: .whitespacesAndNewlines).count < 3 { // Örnek
            errorMessage = "Lütfen geçerli bir CVV girin."; return
        }
        
        // En önemlisi: İşin tamamlandığı onaylanmış mı?
        guard jobCompletionConfirmed else {
            errorMessage = "Lütfen işin başarıyla tamamlandığını onaylayın."; return
        }

        isLoading = true
        errorMessage = nil
        paymentSuccessful = false

        let dataToUpdate: [String: Any] = [
                    "status": AppointmentStatus.completed.rawValue, // YENİ: Ödeme sonrası status .completed oluyor
                    "isPaymentConfirmedByCustomer": true,
                    "paymentConfirmedAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ]

        Task {
                    do {
                        try await firestoreService.updateAppointment(appointmentId: appointment.id!, data: dataToUpdate)
                        print("Simüle ödeme başarılı ve randevu .completed olarak güncellendi.")
                        
                        NotificationCenter.default.post(name: .appointmentUpdated, object: nil, userInfo: ["appointmentId": appointment.id!])

                        isLoading = false
                        paymentSuccessful = true
                    } catch {
                isLoading = false
                errorMessage = "Ödeme işlemi sırasında bir hata oluştu: \(error.localizedDescription)"
                print("HATA (Simüle Ödeme): \(error.localizedDescription)")
            }
        }
    }
}

extension Notification.Name {
    static let appointmentUpdated = Notification.Name("appointmentUpdated")
}
