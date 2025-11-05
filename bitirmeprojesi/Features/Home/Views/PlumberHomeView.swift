// Features/Home/Views/PlumberHomeView.swift
import SwiftUI

struct PlumberHomeView: View {
    @StateObject private var viewModel: PlumberHomeViewModel

    @State private var appointmentToManage: Appointment? = nil
    @State private var showingManageAppointmentSheet = false

    init(sessionManager: SessionManager) {
        _viewModel = StateObject(wrappedValue: PlumberHomeViewModel(sessionManager: sessionManager))
    }

    var body: some View {
        NavigationView {
            ZStack { // <-- 1. Ana ZStack eklendi
                Image("BackgroundPattern") // <-- 2. Arka plan görseli
                    .resizable()
                    .scaledToFill()
                    .opacity(0.13) // İstediğiniz opaklık değeri
                    .frame(width: UIScreen.main.bounds.width)
                    .ignoresSafeArea()

                contentBasedOnState // Mevcut koşullu içerik
            } // ZStack sonu
            .navigationTitle("Bekleyen Talepler")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await viewModel.fetchPendingAppointmentsTask()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise.circle")
                    }
                    .disabled(viewModel.isLoadingPending)
                }
            }
            .sheet(isPresented: $showingManageAppointmentSheet, onDismiss: {
                appointmentToManage = nil
            }) {
                if let appointment = appointmentToManage {
                    ManageAppointmentSheetView(appointment: appointment, plumberHomeViewModel: viewModel)
                } else {
                    Text("Randevu detayı yüklenemedi. Lütfen tekrar deneyin.").padding()
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Content Based on State (ViewBuilder)
    @ViewBuilder
    private var contentBasedOnState: some View {
        if viewModel.isLoadingPending && viewModel.pendingAppointments.isEmpty { // Sadece ilk yüklemede tam ekran göster
            VStack {
                Spacer()
                ProgressView("Randevu Talepleri Yükleniyor...")
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // .background(.clear) // Zaten ZStack sayesinde şeffaf olacak
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 15) {
                Spacer()
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 50)).foregroundColor(.red).padding(.bottom, 10)
                Text(errorMessage)
                    .foregroundColor(.red).multilineTextAlignment(.center).padding(.horizontal)
                Button("Tekrar Dene") {
                    Task {
                        await viewModel.fetchPendingAppointmentsTask()
                    }
                }
                .padding(.top).buttonStyle(.borderedProminent).tint(.blue)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).padding()
            // .background(.clear)
        } else if viewModel.pendingAppointments.isEmpty {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "tray.fill")
                    .font(.system(size: 60)).foregroundColor(.gray.opacity(0.7))
                Text("Bekleyen yeni randevu talebiniz bulunamadı.")
                    .font(.title3).foregroundColor(.gray).multilineTextAlignment(.center).padding(.horizontal)
                Button("Yenile") {
                    Task {
                        await viewModel.fetchPendingAppointmentsTask()
                    }
                }
                .buttonStyle(.bordered)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // .background(.clear)
        } else {
            List {
                Section(
                    header: Text("Yeni Randevu Talepleri (\(viewModel.pendingAppointments.count))")
                                .font(.headline).textCase(nil) // textCase(nil) başlığın otomatik büyük harf olmasını engeller
                ) {
                    ForEach(viewModel.pendingAppointments) { appointment in
                        PendingAppointmentRow(appointment: appointment) // Bu View'ın kendi stilini yönettiğini varsayıyoruz
                            .contentShape(Rectangle()) // Tıklanabilir alanı tüm satıra yayar
                            .onTapGesture {
                                self.appointmentToManage = appointment
                                self.showingManageAppointmentSheet = true
                            }
                           
                    }
                }
            }
            .listStyle(InsetGroupedListStyle()) // Bu stil, section'ları kart gibi gösterir
            .scrollContentBackground(.hidden) // <-- 3. List'in kendi arka planını gizle
            .refreshable {
                await viewModel.fetchPendingAppointmentsTask()
            }
            // Yükleme devam ederken ve listede öğe varsa küçük bir progress bar (opsiyonel)
            .overlay(alignment: .top) {
                if viewModel.isLoadingPending && !viewModel.pendingAppointments.isEmpty {
                    ProgressView().padding(.top, 8)
                }
            }
        }
    }
}

// MARK: - Preview
struct PlumberHomeView_Previews: PreviewProvider {
    static var previews: some View {
        // SessionManager ve User mock'ları burada tanımlanmalı
        let mockSessionManager = SessionManager()
        let mockPlumber = User(uid: "plumberPreview123", email: "plumber@example.com", fullName: "Test Tesisatçı", userType: .plumber)
        mockSessionManager.currentUser = mockPlumber 
        mockSessionManager.isLoadingAuthState = false
        
        return PlumberHomeView(sessionManager: mockSessionManager)
            .previewDisplayName("Bekleyen Talepler")
    }
}

