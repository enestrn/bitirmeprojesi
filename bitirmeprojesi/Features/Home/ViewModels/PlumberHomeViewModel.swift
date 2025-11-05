// Features/Home/ViewModels/PlumberHomeViewModel.swift
import Foundation
import Combine
import FirebaseFirestore // Timestamp için

@MainActor // Sınıfın tamamı MainActor üzerinde çalışacak
class PlumberHomeViewModel: ObservableObject {

    // MARK: - Published Properties
    @Published var pendingAppointments: [Appointment] = []
    @Published var isLoadingPending = false
    @Published var errorMessage: String?
    @Published var selectedAppointmentForManagement: Appointment? = nil

    // MARK: - Services & Managers
    private let firestoreService: FirestoreService
    public let sessionManager: SessionManager

    init(sessionManager: SessionManager, firestoreService: FirestoreService = .shared) {
        self.sessionManager = sessionManager
        self.firestoreService = firestoreService
        print("PlumberHomeViewModel initialized")
        
        Task {
            await fetchPendingAppointmentsTask()
        }
    }

    // MARK: - Data Fetching
    func fetchPendingAppointmentsTask() async {
        guard let plumberUser = sessionManager.currentUser, plumberUser.userType == .plumber else {
            self.errorMessage = "Geçerli bir tesisatçı oturumu bulunamadı."
            // self.isLoadingPending = false // Zaten aşağıda false yapılıyor
            return
        }
        
        // plumberUser.uid her zaman dolu olmalı eğer currentUser nil değilse.
        let plumberId = plumberUser.uid
        
        if !self.isLoadingPending {
             self.isLoadingPending = true
        }
        self.errorMessage = nil
        
        do {
            // DÜZELTME: Yeni fetchAppointments fonksiyonunu doğru parametrelerle çağır
            let fetchedAppointments = try await firestoreService.fetchAppointments(
                forUserId: plumberId,                   // Doğru parametre adı
                asUserRole: .plumber,                 // Doğru parametre adı ve değeri
                statusFilter: .pending,               // Doğru parametre adı
                sortByDateDescending: true            
            )
            self.pendingAppointments = fetchedAppointments
            print("PlumberHomeViewModel: \(fetchedAppointments.count) bekleyen randevu yüklendi.")
        } catch {
            self.errorMessage = "Bekleyen randevu talepleri yüklenirken bir hata oluştu."
            print("HATA (Bekleyen Randevular - Task): \(error.localizedDescription)")
        }
        self.isLoadingPending = false
    }

    // MARK: - Appointment Actions
    
    func confirmAppointment(appointment: Appointment,
                            confirmationDate: Date? = nil,
                            estimatedPrice: Double?,
                            notes: String?) async {
        guard let appointmentId = appointment.id else {
            await MainActor.run { self.errorMessage = "Onaylanacak randevunun ID'si bulunamadı." }
            return
        }
        if appointment.status == .pending && estimatedPrice == nil {
                    await MainActor.run { self.errorMessage = "Lütfen bir hizmet bedeli girin." }
                    return
                }
        let confirmedTimestamp = (confirmationDate != nil) ? Timestamp(date: confirmationDate!) : appointment.requestedDateTime
                
        var dataToUpdate: [String: Any] = [
            "status": AppointmentStatus.confirmed.rawValue,
            "confirmedDateTime": confirmedTimestamp,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        if let price = estimatedPrice { // Fiyatı ekle
                    dataToUpdate["estimatedPrice"] = price
                    dataToUpdate["priceCurrency"] = "TRY" // Varsayılan para birimi
                }
        if let plumberNote = notes, !plumberNote.isEmpty {
            dataToUpdate["plumberNotes"] = plumberNote
        }
        
        await updateAppointmentAndRefreshList(appointmentId: appointmentId, data: dataToUpdate, successMessage: "Randevu teklifi gönderildi ve onaylandı.")
           }

    func rejectAppointment(appointment: Appointment, reason: String?) async {
        guard let appointmentId = appointment.id else {
            await MainActor.run { self.errorMessage = "Reddedilecek randevunun ID'si bulunamadı." }
            return
        }
        
        var dataToUpdate: [String: Any] = [
            "status": AppointmentStatus.cancelledByPlumber.rawValue,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        if let rejectionReason = reason, !rejectionReason.isEmpty {
            dataToUpdate["cancellationReason"] = rejectionReason
        }
        
        await updateAppointmentAndRefreshList(appointmentId: appointmentId, data: dataToUpdate, successMessage: "Randevu başarıyla reddedildi.")
    }
    
    private func updateAppointmentAndRefreshList(appointmentId: String, data: [String: Any], successMessage: String) async {
        await MainActor.run { self.errorMessage = nil }

        do {
            try await firestoreService.updateAppointment(appointmentId: appointmentId, data: data)
            print(successMessage)
            await fetchPendingAppointmentsTask()
        } catch {
            await MainActor.run {
                self.errorMessage = "Randevu güncellenirken bir hata oluştu: \(error.localizedDescription)"
            }
            print("HATA (Randevu Güncelleme - ID: \(appointmentId)): \(error.localizedDescription)")
        }
    }
}
