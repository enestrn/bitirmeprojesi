//
//  AppointmentDetailViewModel.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

import Foundation
import Combine
import FirebaseFirestore // Timestamp için

@MainActor
class AppointmentDetailViewModel: ObservableObject {
    
    @Published var appointment: Appointment // Görüntülenen randevu
    @Published var plumberDetails: User?
    @Published var isLoadingAction = false
    @Published var actionError: String?
    @Published var actionSuccessMessage: String?
    
    private let firestoreService: FirestoreService
    private let sessionManager: SessionManager // Mevcut kullanıcıyı ve rolünü bilmek için
    private var appointmentUpdateCancellable: AnyCancellable? // Yeni cancellable


    init(appointment: Appointment, sessionManager: SessionManager, firestoreService: FirestoreService = .shared) {
        self.appointment = appointment
        self.sessionManager = sessionManager
        self.firestoreService = firestoreService
        print("AppointmentDetailViewModel initialized for appointment ID: \(appointment.id ?? "N/A")")
        fetchPlumberDetails() // Tesisatçı detaylarını çek
    }
    func fetchPlumberDetails() {
            // plumberId'nin boş olmadığından emin ol
            guard !appointment.plumberId.isEmpty else {
                print("AppointmentDetailViewModel: Plumber ID boş, tesisatçı detayları çekilemiyor.")
                // actionError = "Tesisatçı bilgileri yüklenemedi (ID eksik)." // Opsiyonel
                return
            }
        Task {
                    do {
                        print("AppointmentDetailViewModel: Fetching plumber details for ID: \(appointment.plumberId)")
                        self.plumberDetails = try await firestoreService.fetchUser(uid: appointment.plumberId)
                        if self.plumberDetails != nil {
                            print("AppointmentDetailViewModel: Plumber details fetched: \(self.plumberDetails!.fullName)")
                        } else {
                            print("AppointmentDetailViewModel WARN: Plumber with ID \(appointment.plumberId) not found in Firestore.")
                            // actionError = "Tesisatçı bilgileri bulunamadı." // Opsiyonel
                        }
                    } catch {
                        print("HATA: Tesisatçı detayları çekilemedi: \(error.localizedDescription)")
                        // actionError = "Tesisatçı bilgileri yüklenirken bir hata oluştu." // Opsiyonel
                    }
                }
            }
    
    private func setupAppointmentUpdateListener() {
        appointmentUpdateCancellable = NotificationCenter.default.publisher(for: .appointmentUpdated)
            .compactMap { $0.userInfo?["appointmentId"] as? String }
            .filter { [weak self] updatedAppointmentId in
                guard let self = self else { return false }
                return self.appointment.id == updatedAppointmentId // Sadece bu ViewModel'in randevusu güncellendiyse
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in // updatedAppointmentId'yi kullanmıyoruz, direkt refresh yapıyoruz
                print("AppointmentDetailViewModel: Appointment updated notification received. Refreshing appointment details...")
                self?.refreshAppointmentDetails()
            }
        // .store(in: &cancellables) // Eğer birden fazla varsa
    }
    func refreshAppointmentDetails() {
        guard let appointmentId = self.appointment.id else {
            print("AppointmentDetailViewModel: Yenilenecek randevu ID'si bulunamadı.")
            return
        }

        
        Task {
            do {
                if let refreshedAppointment = try await firestoreService.fetchAppointmentById(appointmentId) {
                    self.appointment = refreshedAppointment // @Published appointment güncellenir
                    print("AppointmentDetailViewModel: Randevu detayları Firestore'dan yenilendi.")
                } else {
                    print("AppointmentDetailViewModel: Yenilenecek randevu Firestore'da bulunamadı.")

                }
            } catch {
                print("HATA (Randevu Detayı Yenileme - ViewModel): \(error.localizedDescription)")
            }
        }
    }

    
    // MARK: - Müşteri Aksiyonları
    func customerCancelAppointment(reason: String? = "Müşteri tarafından iptal edildi.") async {
        guard let appointmentId = appointment.id, sessionManager.currentUser?.uid == appointment.customerId else {
            actionError = "Randevu iptal edilemedi. Yetki veya ID sorunu."
            return
        }
        
        // Sadece belirli durumlardaki randevular iptal edilebilir
        guard appointment.status == .pending || appointment.status == .confirmed else {
            actionError = "Bu durumdaki bir randevu iptal edilemez."
            return
        }
        
        isLoadingAction = true
        actionError = nil
        actionSuccessMessage = nil
        
        let dataToUpdate: [String: Any] = [
            "status": AppointmentStatus.cancelledByCustomer.rawValue,
            "cancellationReason": reason ?? "Belirtilmedi",
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        do {
            try await firestoreService.updateAppointment(appointmentId: appointmentId, data: dataToUpdate)
            // Lokal appointment objesini de güncelle (UI'ın hemen yansıması için)
            self.appointment.status = .cancelledByCustomer
            self.appointment.cancellationReason = reason
            self.appointment.updatedAt = Timestamp(date: Date()) // Yaklaşık bir değer
            actionSuccessMessage = "Randevu başarıyla iptal edildi."
            print(actionSuccessMessage!)
        } catch {
            actionError = "Randevu iptal edilirken hata: \(error.localizedDescription)"
            print("HATA (Müşteri Randevu İptal): \(error.localizedDescription)")
        }
        isLoadingAction = false
    }

    // MARK: - Tesisatçı Aksiyonları

    func plumberCompleteAppointment() async {
        guard let appointmentId = appointment.id, sessionManager.currentUser?.uid == appointment.plumberId else {
            actionError = "İş tamamlanamadı. Yetki veya ID sorunu."
            return
        }
        
        guard appointment.status == .confirmed else {
                    actionError = "Sadece onaylanmış randevular tamamlanmak üzere işaretlenebilir." // Mesaj güncellendi
                    return
                }
        
        isLoadingAction = true
        actionError = nil
        actionSuccessMessage = nil
        
        let dataToUpdate: [String: Any] = [
            "status": AppointmentStatus.awaitingPayment.rawValue, // DEĞİŞTİ: .completed -> .awaitingPayment
            "updatedAt": FieldValue.serverTimestamp()
            ]
        
        do {
            try await firestoreService.updateAppointment(appointmentId: appointment.id!, data: dataToUpdate)
            // Lokal modeli de güncelle
            self.appointment.status = .awaitingPayment
            self.appointment.updatedAt = Timestamp(date: Date()) // Yaklaşık değer
            actionSuccessMessage = "İş tamamlandı olarak işaretlendi. Müşteri ödeme onayı bekleniyor." // Mesaj güncellendi
            print(actionSuccessMessage!)
            // NotificationCenter ile listelerin güncellenmesi için bildirim yayınlanabilir
            NotificationCenter.default.post(name: .appointmentUpdated, object: nil, userInfo: ["appointmentId": appointment.id!])
                } catch {
            actionError = "İş tamamlanırken hata: \(error.localizedDescription)"
            print("HATA (Tesisatçı İşi Tamamla): \(error.localizedDescription)")
        }
        isLoadingAction = false
    }
    
}
