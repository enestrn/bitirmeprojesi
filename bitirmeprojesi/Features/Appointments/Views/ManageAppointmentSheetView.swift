// Features/Appointments/Views/ManageAppointmentSheetView.swift
import SwiftUI
import FirebaseCore
import FirebaseFirestore

struct ManageAppointmentSheetView: View {
    let appointment: Appointment
    @ObservedObject var plumberHomeViewModel: PlumberHomeViewModel // Değişiklikleri ana listeye yansıtmak için
    @Environment(\.presentationMode) var presentationMode

    // State değişkenleri
    @State private var plumberConfirmationNotes: String
    @State private var rejectionReason: String = ""
    @State private var showingRejectionAlert = false
    @State private var confirmationDate: Date
    @State private var estimatedPriceString: String = "" // Fiyat girişi için
    @State private var navigateToChatFromManage = false
    @State private var customerForChat: User? = nil
    @State private var chatIdForManage: String? = nil

    init(appointment: Appointment, plumberHomeViewModel: PlumberHomeViewModel) {
        self.appointment = appointment
        self.plumberHomeViewModel = plumberHomeViewModel
        // Başlangıç değerlerini ata
        _confirmationDate = State(initialValue: appointment.requestedDateTime.dateValue())
        _plumberConfirmationNotes = State(initialValue: appointment.plumberNotes ?? "") // Mevcut notu yükle
        
        // Mevcut bir tahmini fiyat varsa, onu TextField'a yansıt
        if let price = appointment.estimatedPrice {

            _estimatedPriceString = State(initialValue: String(format: "%.2f", price).replacingOccurrences(of: ",", with: "."))
        }
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Randevu Detayları")) {
                    InfoRow(label: "Müşteri", value: appointment.customerName)
                    InfoRow(label: "Talep Tarihi", value: formatDate(appointment.requestedDateTime.dateValue()))
                    VStack(alignment: .leading) {
                        Text("Adres:").font(.caption).foregroundColor(.gray)
                        Text(formatAddress(appointment.address))
                    }
                    VStack(alignment: .leading) {
                        Text("Sorun Açıklaması:").font(.caption).foregroundColor(.gray)
                        Text(appointment.problemDescription)
                    }
                }
                
                // Sadece bekleyen randevular için fiyat, onay notu ve tarih/saat girişi
                if appointment.status == .pending {
                    Section(header: Text("Teklif ve Onay Detayları")) {
                        HStack {
                            Text("Hizmet Bedeli (\(Locale.current.currencySymbol ?? "TRY")):")
                            Spacer()
                            TextField("Fiyat Girin", text: $estimatedPriceString)
                                .keyboardType(.decimalPad) // Ondalıklı sayı girişi için
                                .multilineTextAlignment(.trailing)
                        }
                        
                        DatePicker(
                            "Onaylanacak Randevu Zamanı",
                            selection: $confirmationDate,
                            in: Date()..., // Geçmişe tarih seçilemesin
                            displayedComponents: [.date, .hourAndMinute]
                        )

                        VStack(alignment: .leading) {
                            Text("Müşteriye Not (Opsiyonel):").font(.caption).foregroundColor(.gray)
                            TextEditor(text: $plumberConfirmationNotes)
                                .frame(minHeight: 60, maxHeight: 100)
                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                        }
                    }
                } else if appointment.status == .confirmed {
                    // Onaylanmışsa, daha önce girilen fiyatı ve notu göster
                    Section(header: Text("Onaylanan Detaylar")) {
                        if let price = appointment.estimatedPrice {
                            InfoRow(label: "Anlaşılan Fiyat", value: String(format: "%.2f \(appointment.priceCurrency ?? "TRY")", price))
                        }
                        if let notes = appointment.plumberNotes, !notes.isEmpty {
                            VStack(alignment: .leading) {
                                Text("Gönderdiğiniz Not:").font(.caption).foregroundColor(.gray)
                                Text(notes)
                            }
                        }
                        if let confDate = appointment.confirmedDateTime {
                             InfoRow(label: "Onaylanan Zaman", value: formatDate(confDate.dateValue()))
                        }
                    }
                }


                Section(header: Text("Aksiyonlar")) {
                    if appointment.status == .pending {
                        Button(action: {
                            // String'i Double'a çevirirken lokalizasyona dikkat et (örn: "." vs ",")
                            let priceStringForConversion = estimatedPriceString.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
                            let priceDouble = Double(priceStringForConversion)
                            
                            Task {
                                await plumberHomeViewModel.confirmAppointment(
                                    appointment: appointment,
                                    confirmationDate: confirmationDate,
                                    estimatedPrice: priceDouble, // Fiyatı gönder
                                    notes: plumberConfirmationNotes.isEmpty ? nil : plumberConfirmationNotes
                                )
                                presentationMode.wrappedValue.dismiss()
                            }
                        }) {
                            HStack { Image(systemName: "checkmark.circle.fill"); Text("Teklifi Gönder ve Onayla") }
                            .foregroundColor(.green)
                        }
                        .disabled(isConfirmButtonDisabled()) // Fiyat girilmemişse veya geçersizse pasif yap
                    }

                    if appointment.status == .pending || appointment.status == .confirmed {
                        Button(action: { showingRejectionAlert = true }) {
                            HStack { Image(systemName: "xmark.circle.fill"); Text("Randevuyu Reddet") }
                            .foregroundColor(.red)
                        }
                    }
                    
                    Button(action: {
                        Task {
                            guard let currentUser = plumberHomeViewModel.sessionManager.currentUser else { return } // Tesisatçı
                            // Müşterinin User objesini çek
                            if let customerDetails = try? await FirestoreService.shared.fetchUser(uid: appointment.customerId) {
                                self.customerForChat = customerDetails
                                do {
                                    self.chatIdForManage = try await ChatService.shared.getOrCreateChat(
                                        withUser1: currentUser,
                                        user2: customerDetails
                                    )
                                    self.navigateToChatFromManage = true
                                } catch {
                                    print("HATA (ManageAppointment): Sohbet başlatılamadı - \(error.localizedDescription)")
                                }
                            } else {
                                print("HATA (ManageAppointment): Müşteri bilgileri çekilemedi.")
                            }
                        }
                    }) {
                        HStack { Image(systemName: "message.fill"); Text("Müşteriyle İletişime Geç") }
                        .foregroundColor(.blue)
                    }
                    .background(
                        NavigationLink(
                            destination: ChatMessageView(
                                chatId: chatIdForManage ?? "error_chat_id",
                                currentUser: plumberHomeViewModel.sessionManager.currentUser!, // Tesisatçı
                                otherUser: customerForChat ?? User.emptyPlaceholder()
                            ),
                            isActive: $navigateToChatFromManage
                        ) { EmptyView() }
                    )
                }
                
                if plumberHomeViewModel.isLoadingPending {
                    Section { HStack { Spacer(); ProgressView("İşlem yapılıyor..."); Spacer() } }
                }
                if let errorMsg = plumberHomeViewModel.errorMessage {
                     Section { Text("Hata: \(errorMsg)").foregroundColor(.red) }
                }
            }
            .navigationTitle(appointment.status == .pending ? "Randevu Teklifi Yönetimi" : "Randevu Yönetimi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") { presentationMode.wrappedValue.dismiss() }
                }
            }
            .alert("Randevuyu Reddet", isPresented: $showingRejectionAlert, actions: {
                TextField("Reddetme Sebebi (Opsiyonel)", text: $rejectionReason)
                Button("Gönder", role: .destructive) {
                    Task {
                        await plumberHomeViewModel.rejectAppointment(
                            appointment: appointment,
                            reason: rejectionReason.isEmpty ? nil : rejectionReason
                        )
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                Button("İptal", role: .cancel) {}
            }, message: {
                Text("Bu randevu talebini reddetmek istediğinizden emin misiniz? Müşteriye bildirim gidecektir.")
            })
        }
    }
    
    // Onayla butonunu pasif yapmak için yardımcı fonksiyon
    private func isConfirmButtonDisabled() -> Bool {
        if appointment.status == .pending {
            // Fiyat alanı boşsa veya geçerli bir sayı değilse (ve 0'dan büyük değilse) butonu pasif yap
            let priceStringForValidation = estimatedPriceString.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
            guard let price = Double(priceStringForValidation), price > 0 else {
                return true // Geçersiz veya boş fiyat
            }
            return false // Geçerli fiyat girilmiş
        }
        return true // Diğer durumlarda zaten onay butonu görünmüyor veya farklı bir mantık geçerli olmalı
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy, HH:mm"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }
       
    private func formatAddress(_ address: Address) -> String {
        var parts: [String] = []
        if let street = address.street, !street.isEmpty { parts.append(street) }
        if let city = address.city, !city.isEmpty { parts.append(city) }
        if let postalCode = address.postalCode, !postalCode.isEmpty { parts.append(postalCode) }
        return parts.joined(separator: "\n")
    }
}


// MARK: - Preview
struct ManageAppointmentSheetView_Previews: PreviewProvider {
    static var previews: some View {
        let mockAddress = Address(street: "123 Test Sok.", city: "Örnekşehir", postalCode: "34000")
        
        // Bekleyen randevu örneği
        let pendingAppointment = Appointment(
            id: "apptPending123", customerId: "cust123", plumberId: "plum123",
            customerName: "Ali Veli", plumberName: "Ayşe Usta",
            problemDescription: "Mutfak lavabosu tıkandı.", address: mockAddress,
            requestedDateTime: Timestamp(date: Date().addingTimeInterval(86400)), status: .pending
        )
        
        // Onaylanmış randevu örneği (fiyat ve not ile)
        let confirmedAppointment = Appointment(
            id: "apptConfirmed456", customerId: "cust456", plumberId: "plum123",
            customerName: "Zeynep Kaya", plumberName: "Ayşe Usta",
            problemDescription: "Kombi çalışmıyor.", address: mockAddress,
            requestedDateTime: Timestamp(date: Date().addingTimeInterval(172800)),
            confirmedDateTime: Timestamp(date: Date().addingTimeInterval(173000)),
            status: .confirmed,
            estimatedPrice: 250.00, priceCurrency: "TRY",
            plumberNotes: "Parça değişimi gerekebilir, gelince bakacağım."
        )
        
        let mockSessionManager = SessionManager()
        let mockPlumberUser = User(uid: "plum123", email: "plumber@example.com", fullName: "Ayşe Usta", userType: .plumber)
        mockSessionManager.currentUser = mockPlumberUser
        mockSessionManager.isLoadingAuthState = false

        let mockViewModel = PlumberHomeViewModel(sessionManager: mockSessionManager)

        return Group {
            ManageAppointmentSheetView(appointment: pendingAppointment, plumberHomeViewModel: mockViewModel)
                .previewDisplayName("Bekleyen Randevu (Teklif)")
            
            ManageAppointmentSheetView(appointment: confirmedAppointment, plumberHomeViewModel: mockViewModel)
                .previewDisplayName("Onaylanmış Randevu")
        }
    }
}
