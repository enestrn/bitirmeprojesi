// Features/Appointments/Views/AppointmentDetailView.swift
import SwiftUI
import FirebaseFirestore // Timestamp için

struct AppointmentDetailView: View {
    @StateObject private var viewModel: AppointmentDetailViewModel
    @EnvironmentObject var sessionManager: SessionManager // Mevcut kullanıcıyı bilmek için
    @Environment(\.presentationMode) var presentationMode

    @State private var customerCancellationReason: String = ""
    @State private var showingCancelAlert = false
    @State private var showingReviewSheet = false
    @State private var showingSimulatedPaymentSheet = false
    @State private var navigateToChatFromAppointment = false
    @State private var chatPartnerForAppointment: User? = nil // Mesajlaşılacak kişi
    @State private var chatIdForAppointment: String? = nil

    init(appointment: Appointment, sessionManager: SessionManager) {
        _viewModel = StateObject(wrappedValue: AppointmentDetailViewModel(appointment: appointment, sessionManager: sessionManager))
    }

    var body: some View {
        ZStack {
            Image("BackgroundPattern")
                .resizable()
                .scaledToFill()
                .opacity(0.13)
                .ignoresSafeArea()

            Form {
                Section(header: Text("Randevu Bilgileri")) {
                    InfoRow(label: "Durum", value: viewModel.appointment.status.displayName)
                        .foregroundColor(statusColor(for: viewModel.appointment.status))
                    
                    InfoRow(label: (sessionManager.currentUser?.userType == .customer ? "Tesisatçı" : "Müşteri"),
                            value: (sessionManager.currentUser?.userType == .customer ? viewModel.appointment.plumberName : viewModel.appointment.customerName))
                    
                    InfoRow(label: "Talep Tarihi", value: formatDate(viewModel.appointment.requestedDateTime.dateValue()))
                    
                    if let confirmedDate = viewModel.appointment.confirmedDateTime {
                        InfoRow(label: "Onaylanan Tarih", value: formatDate(confirmedDate.dateValue()))
                    }
                    if viewModel.appointment.status == .confirmed || viewModel.appointment.status == .completed {
                                        if let price = viewModel.appointment.estimatedPrice {
                                            InfoRow(label: "Hizmet Bedeli", value: String(format: "%.2f %@", price, viewModel.appointment.priceCurrency ?? "TRY"))
                                                .fontWeight(.bold)
                                        }
                                    }
                }

                Section(header: Text("Adres ve Sorun")) {
                    VStack(alignment: .leading) {
                        Text("Adres:").font(.caption).foregroundColor(.gray)
                        Text(formatAddress(viewModel.appointment.address))
                    }
                    VStack(alignment: .leading) {
                        Text("Sorun Açıklaması:").font(.caption).foregroundColor(.gray)
                        Text(viewModel.appointment.problemDescription)
                    }
                }

                if let notes = viewModel.appointment.plumberNotes, !notes.isEmpty, sessionManager.currentUser?.userType == .customer {
                                Section(header: Text("Tesisatçının Notu")) {
                                    Text(notes)
                                        .font(.callout)
                                }
                            }
                if let notes = viewModel.appointment.customerNotes, !notes.isEmpty, sessionManager.currentUser?.userType == .plumber {
                    Section(header: Text("Müşteri Notu")) { Text(notes) }
                }
                if let reason = viewModel.appointment.cancellationReason, !reason.isEmpty {
                    Section(header: Text("İptal/Red Sebebi")) { Text(reason).foregroundColor(.red) }
                }

                // Aksiyonlar Bölümü
                if let currentUser = sessionManager.currentUser {
                    Section(header: Text("Aksiyonlar")) {
                        // Müşteri Aksiyonları
                        if currentUser.userType == .customer {

                                                if viewModel.appointment.status == .pending || viewModel.appointment.status == .confirmed {
                                                    Button("Randevuyu İptal Et", role: .destructive) { showingCancelAlert = true }
                                                }
                            
                            if viewModel.appointment.status == .awaitingPayment && !(viewModel.appointment.isPaymentConfirmedByCustomer ?? false) {
                                                        Button("Ödeme Yap ve İşi Onayla") {
                                                            showingSimulatedPaymentSheet = true
                                                        }
                                                        .foregroundColor(.green)
                                                    }
                            
                            if viewModel.appointment.status == .completed {
                                                        Button("Hizmeti Değerlendir") {
                                                            showingReviewSheet = true
                                                        }
                                                        .foregroundColor(.orange)
                                                    }
                                                }
                        // Tesisatçı Aksiyonları
                        else if currentUser.userType == .plumber {
                            if viewModel.appointment.status == .confirmed {
                                Button("İşi Tamamla (Ödeme Beklenecek)") {
                                    Task { await viewModel.plumberCompleteAppointment() }
                                }
                                .disabled(viewModel.isLoadingAction)
                            }
                           
                        }
                        
                        Button("Karşı Tarafla İletişime Geç") {
                                                Task {
                                                    let otherUserId = currentUser.userType == .customer ? viewModel.appointment.plumberId : viewModel.appointment.customerId
                                                    
                                                    
                                                    // Karşı tarafın User objesini Firestore'dan çek
                                                    if let otherUserDetails = try? await FirestoreService.shared.fetchUser(uid: otherUserId) {
                                                        self.chatPartnerForAppointment = otherUserDetails
                                                        do {
                                                            self.chatIdForAppointment = try await ChatService.shared.getOrCreateChat(
                                                                withUser1: currentUser,
                                                                user2: otherUserDetails
                                                            )
                                                            self.navigateToChatFromAppointment = true
                                                        } catch {
                                                            print("HATA (AppointmentDetail): Sohbet başlatılamadı - \(error.localizedDescription)")
                                                        }
                                                    } else {
                                                        print("HATA (AppointmentDetail): Karşı taraf kullanıcı bilgileri çekilemedi.")
                                                    }
                                                }
                                            }
                                            .disabled(viewModel.isLoadingAction)
                                        }
                                    }
                
                if viewModel.isLoadingAction {
                    Section { HStack { Spacer(); ProgressView("İşlem yapılıyor..."); Spacer() } }
                }
                if let actionError = viewModel.actionError {
                    Section { Text(actionError).foregroundColor(.red) }
                }
                if let successMsg = viewModel.actionSuccessMessage {
                    Section { Text(successMsg).foregroundColor(.green) }
                }
            }
            .listStyle(.insetGrouped)
            .padding(.horizontal)
            .scrollContentBackground(.hidden)
            .navigationTitle("Randevu Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Randevuyu İptal Et", isPresented: $showingCancelAlert, actions: {
                TextField("İptal Sebebi (Opsiyonel)", text: $customerCancellationReason)
                Button("Evet, İptal Et", role: .destructive) {
                    Task { await viewModel.customerCancelAppointment(reason: customerCancellationReason.isEmpty ? nil : customerCancellationReason) }
                }
                Button("Vazgeç", role: .cancel) {}
            }, message: {
                Text("Bu randevuyu iptal etmek istediğinizden emin misiniz?")
            })
            .sheet(isPresented: $showingReviewSheet) {
                if let customer = sessionManager.currentUser, let plumberToReview = viewModel.plumberDetails {
                    ReviewSubmissionView(appointment: viewModel.appointment, plumber: plumberToReview, customer: customer)
                } else {
                    VStack {
                        if viewModel.plumberDetails == nil {
                            ProgressView("Tesisatçı bilgileri yükleniyor...")
                        } else {
                            Text("Değerlendirme formu için gerekli bilgiler yüklenemedi.")
                        }
                    }
                    .padding()
                }
            }
            .sheet(isPresented: $showingSimulatedPaymentSheet, onDismiss: {

                    }) {

                        SimulatedPaymentView(appointment: viewModel.appointment)
                            .environmentObject(sessionManager) // ViewModel'i içinde sessionManager'a erişebilir
                    }
            .onChange(of: viewModel.appointment.status) { newStatus in // Eski iOS versiyonları için (of: value, perform: action)
                print("Appointment status changed to: \(newStatus)")
                if newStatus == .cancelledByCustomer || newStatus == .completed {

                }
            }
            .background(
                        NavigationLink(
                            destination: ChatMessageView(
                                chatId: chatIdForAppointment ?? "error_chat_id",
                                currentUser: sessionManager.currentUser!, // Bu noktada nil olmamalı
                                otherUser: chatPartnerForAppointment ?? User.emptyPlaceholder() // Placeholder User gerekebilir
                            ),
                            isActive: $navigateToChatFromAppointment
                        ) { EmptyView() }
                    )
        }
    }
    

    // MARK: - Helper Functions (Struct içinde olmalı)
    private func statusColor(for status: AppointmentStatus) -> Color {
        switch status {
        case .pending: return .orange
        case .confirmed: return .blue
        case .completed: return .green
        case .cancelledByCustomer, .cancelledByPlumber: return .red
        default: return .gray
        }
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
