// Features/Appointments/Views/AppointmentsListView.swift
import SwiftUI
import FirebaseFirestore // AppointmentStatus gibi enum'lar için (ViewModel'e taşınabilir)

struct AppointmentsListView: View {
    @EnvironmentObject var sessionManager: SessionManager
    @StateObject private var viewModel: AppointmentsViewModel

    init(sessionManager: SessionManager) {
        _viewModel = StateObject(wrappedValue: AppointmentsViewModel(sessionManager: sessionManager))
    }

    var body: some View {
        NavigationView {
            ZStack {
                Image("BackgroundPattern")
                    .resizable()
                    .scaledToFill()
                    .opacity(0.13)
                    .frame(width: UIScreen.main.bounds.width)
                    .ignoresSafeArea()

                contentBasedOnState
            }
            .navigationTitle("Randevularım")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {

                        viewModel.fetchUserAppointments()
                    }) {
                        Image(systemName: "arrow.clockwise.circle")
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .alert("Randevuyu Sil", isPresented: $viewModel.showingDeleteConfirmationAlert, presenting: viewModel.appointmentToDelete) { appointmentToDelete in
                Button("Evet, Sil", role: .destructive) {
                    viewModel.confirmAndDeleteAppointment()
                }
                Button("Vazgeç", role: .cancel) {
                    viewModel.appointmentToDelete = nil // Sadece seçimi temizle
                }
            } message: { appointmentToDelete in

                Text("Bu randevu kaydı kalıcı olarak silinecektir. Bu işlem geri alınamaz. Emin misiniz?")
            }
        }
        .navigationViewStyle(.stack)
    }

    @ViewBuilder
    private var contentBasedOnState: some View {
        if viewModel.isLoading && viewModel.appointments.isEmpty {
            VStack {
                Spacer()
                ProgressView("Randevular Yükleniyor...")
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 50)).foregroundColor(.red)
                Text(errorMessage)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Button("Tekrar Dene") {
                    viewModel.fetchUserAppointments()
                }
                .buttonStyle(.borderedProminent).tint(.blue)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).padding()
        } else if viewModel.appointments.isEmpty {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "calendar.badge.exclamationmark")
                    .font(.system(size: 60)).foregroundColor(.gray.opacity(0.7))
                Text("Henüz hiç randevunuz bulunmuyor.")
                    .font(.title3).foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Button("Randevuları Yenile") {
                    viewModel.fetchUserAppointments()
                }
                .buttonStyle(.bordered)
                .padding(.top)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(viewModel.appointments) { appointment in
                    NavigationLink(
                        destination: AppointmentDetailView(appointment: appointment, sessionManager: sessionManager)
                    ) {
                        AppointmentRowView(appointment: appointment)
                    }
                    .listRowBackground(Color.clear)
                   
                }
                .onDelete(perform: viewModel.handleDeleteSwipe) // ViewModel'deki yeni fonksiyonu çağır
            }
            .listStyle(InsetGroupedListStyle())
            .scrollContentBackground(.hidden)
            .refreshable {
                viewModel.fetchUserAppointments()
            }
        }
    }

}

// MARK: - Preview
struct AppointmentsListView_Previews: PreviewProvider {
    static var previews: some View {
        let mockSessionManager = SessionManager()
        let customer = User(uid: "cust1", email: "c@e.com", fullName: "Müşteri Ali", userType: .customer)
        mockSessionManager.currentUser = customer // currentUser'ı set et
        mockSessionManager.isLoadingAuthState = false // Yükleme durumunu false yap

        return AppointmentsListView(sessionManager: mockSessionManager)
    }
}
