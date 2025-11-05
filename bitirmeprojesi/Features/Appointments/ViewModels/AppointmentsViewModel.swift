// Features/Appointments/ViewModels/AppointmentsViewModel.swift
import Foundation
import Combine
import FirebaseFirestore // AppointmentStatus gibi enum'lar için gerekebilir

@MainActor
class AppointmentsViewModel: ObservableObject {

    @Published var appointments: [Appointment] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Silme onayı için state'ler
    @Published var showingDeleteConfirmationAlert = false
    @Published var appointmentToDelete: Appointment? = nil

    private let firestoreService: FirestoreService
    private let sessionManager: SessionManager
    private var cancellables = Set<AnyCancellable>()

    init(sessionManager: SessionManager, firestoreService: FirestoreService = .shared) {
        self.sessionManager = sessionManager
        self.firestoreService = firestoreService
        print("AppointmentsViewModel initialized")

        // Mevcut kullanıcı değiştiğinde veya ilk yüklendiğinde randevuları çek
        sessionManager.$currentUser
            .compactMap { $0 } // Sadece nil olmayan kullanıcılar için devam et
            .removeDuplicates { $0.uid == $1.uid } // Aynı kullanıcı için tekrar tekrar çekme
            .sink { [weak self] user in
                print("AppointmentsViewModel: Current user changed or loaded, fetching appointments for \(user.uid)")
                self?.fetchUserAppointments(forUser: user)
            }
            .store(in: &cancellables)
        
        // İlk yükleme (eğer init sırasında currentUser zaten doluysa)
        if let initialUser = sessionManager.currentUser {
            fetchUserAppointments(forUser: initialUser)
        }
    }

    func fetchUserAppointments(forUser user: User? = nil) {
        // Eğer parametre olarak user gelmediyse, sessionManager'dan al
        guard let currentUser = user ?? sessionManager.currentUser else {
            self.errorMessage = "Kullanıcı oturumu bulunamadı."
            self.appointments = [] // Listeyi temizle
            return
        }
        
        if !isLoading { // Zaten yükleniyorsa tekrar başlatma (isteğe bağlı)
            isLoading = true
        }
        errorMessage = nil

        Task {
            do {
                let fetchedAppointments = try await firestoreService.fetchAppointments(
                    forUserId: currentUser.uid,
                    asUserRole: currentUser.userType,
                    statusFilter: nil, // Her zaman tüm durumları çek
                    sortByDateDescending: true // En yeni randevular üste gelsin
                )
                // Ana thread'de atama yapıldığından emin ol (Task zaten @MainActor ile çalışıyor)
                self.appointments = fetchedAppointments
                print("AppointmentsViewModel: \(fetchedAppointments.count) randevu yüklendi (Tümü).")
            } catch {
                self.errorMessage = "Randevular yüklenirken bir hata oluştu: \(error.localizedDescription)"
                print("HATA (Randevular Yükleme): \(error.localizedDescription)")
            }
            self.isLoading = false
        }
    }
    
    /// Belirli bir randevunun silinip silinemeyeceğini kontrol eder.
    func canDeleteAppointment(_ appointment: Appointment) -> Bool {
        let deletableStatuses: [AppointmentStatus] = [
            .completed,
            .cancelledByPlumber,
            .cancelledByCustomer // Müşteri iptal ettiyse
        ]
        return deletableStatuses.contains(appointment.status)
    }

    /// Silme işlemi için onay alert'ini tetikler.
    func requestDeleteConfirmation(for appointment: Appointment) {
        self.appointmentToDelete = appointment
        self.showingDeleteConfirmationAlert = true
    }

    /// Onay sonrası randevuyu siler.
    func confirmAndDeleteAppointment() {
        guard let appointmentToDeleteId = appointmentToDelete?.id else {
            print("HATA: Silinecek randevunun ID'si bulunamadı (confirmAndDelete).")
            self.appointmentToDelete = nil
            self.errorMessage = "Silinecek randevu bulunamadı." // Kullanıcıya geri bildirim
            return
        }
        
        print("AppointmentsViewModel: Randevu silme işlemi başlatılıyor, ID: \(appointmentToDeleteId)")
        // isLoading = true // UI'da genel bir yükleme göstergesi için (opsiyonel)

        Task {
            do {
                try await firestoreService.deleteAppointment(appointmentId: appointmentToDeleteId)
                print("Randevu başarıyla silindi: \(appointmentToDeleteId)")
                // Lokal diziden sil (Firestore listener yoksa veya anında UI güncellemesi için)
                self.appointments.removeAll { $0.id == appointmentToDeleteId }
                // Veya listeyi yeniden çek:
                // if let user = sessionManager.currentUser { fetchUserAppointments(forUser: user) }
            } catch {
                print("HATA: Randevu silinirken hata oluştu (ID: \(appointmentToDeleteId)): \(error.localizedDescription)")
                self.errorMessage = "Randevu silinirken bir hata oluştu. Lütfen tekrar deneyin."
            }
            // isLoading = false // Eğer yukarıda true yapıldıysa
            self.appointmentToDelete = nil // İşlem bittikten sonra state'i temizle
        }
    }
    
    /// `.onDelete` modifier'ı için kullanılacak fonksiyon.
    func handleDeleteSwipe(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        // Dizinin sınırları içinde olduğundan emin ol
        guard index < appointments.count else {
            print("HATA: Silinmek istenen indeks dizi sınırları dışında.")
            return
        }
        let appointment = appointments[index]
        
        if canDeleteAppointment(appointment) {
            requestDeleteConfirmation(for: appointment)
        } else {
            self.errorMessage = "Bu randevu şu anda silinemez. Sadece tamamlanmış, iptal edilmiş veya reddedilmiş randevular silinebilir."
            print("AppointmentsViewModel: Bu randevu silinemez. Durumu: \(appointment.status.displayName)")
            // Hata mesajının kısa bir süre sonra kaybolması için bir mekanizma eklenebilir
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                if self.errorMessage == "Bu randevu şu anda silinemez. Sadece tamamlanmış, iptal edilmiş veya reddedilmiş randevular silinebilir." {
                    self.errorMessage = nil
                }
            }
        }
    }
}
