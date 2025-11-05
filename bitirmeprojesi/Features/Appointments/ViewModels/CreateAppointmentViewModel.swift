//
//  CreateAppointmentViewModel.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 4.06.2025.
//

import Foundation
import Combine
import FirebaseFirestore // Timestamp için

@MainActor
class CreateAppointmentViewModel: ObservableObject {
    
    // MARK: - Passed Properties (Bir önceki ekrandan gelenler)
    let plumber: User
    let customer: User

    // MARK: - Published Properties (Form Alanları)
    @Published var selectedDate: Date = Date()
    @Published var selectedTimeSlot: String?

    @Published var problemDescription: String = ""
    @Published var address: Address
    // MARK: - State Properties
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var appointmentCreatedSuccessfully = false

    // MARK: - Services
    private let firestoreService: FirestoreService

    let availableTimeSlots: [String] = (9...17).map { "\($0):00 - \($0+1):00" }


    init(plumber: User, customer: User, firestoreService: FirestoreService = .shared) {
        self.plumber = plumber
        self.customer = customer
        self.firestoreService = firestoreService
        
        self.address = customer.defaultAddress ?? Address()
        
        
        print("CreateAppointmentViewModel initialized for plumber: \(plumber.fullName) by customer: \(customer.fullName)")
    }

    func createAppointmentRequest() {
        guard validateInputs() else { return }
        
        isLoading = true
        errorMessage = nil
        appointmentCreatedSuccessfully = false

        let requestedTimestamp = Timestamp(date: selectedDate)

        let newAppointment = Appointment(
            customerId: customer.uid,
            plumberId: plumber.uid,
            customerName: customer.fullName,
            plumberName: plumber.fullName,
            customerProfileImageUrl: customer.profileImageUrl, // Müşteri profil resmi
            plumberProfileImageUrl: plumber.profileImageUrl,   // Tesisatçı profil resmi
            serviceType: plumber.expertiseEnumArray.first?.displayName,
            problemDescription: problemDescription,
            address: address, // ViewModel'deki adres
            requestedDateTime: requestedTimestamp,
            status: .pending, // Yeni talep her zaman "pending"
            createdAt: Timestamp(date: Date()), // Şu anki zaman
            updatedAt: Timestamp(date: Date())  // Şu anki zaman
        )

        Task {
            do {
                try await firestoreService.createAppointment(appointment: newAppointment)
                print("Randevu talebi başarıyla oluşturuldu ve Firestore'a kaydedildi.")
                isLoading = false
                appointmentCreatedSuccessfully = true
            } catch {
                isLoading = false
                errorMessage = "Randevu talebi oluşturulurken bir hata oluştu: \(error.localizedDescription)"
                print("HATA (Randevu Oluşturma): \(error.localizedDescription)")
            }
        }
    }

    private func validateInputs() -> Bool {
        errorMessage = nil
        
        if Calendar.current.startOfDay(for: selectedDate) < Calendar.current.startOfDay(for: Date()) {
            errorMessage = "Geçmiş bir tarih için randevu talep edemezsiniz."
            return false
        }
        
        if problemDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "Lütfen sorununuzu kısaca açıklayın."
            return false
        }
        
        if address.street == nil || address.street!.isEmpty ||
           address.city == nil || address.city!.isEmpty {
            errorMessage = "Lütfen geçerli bir adres girin (Sokak ve Şehir zorunludur)."
            return false
        }
        


        return true
    }
}
