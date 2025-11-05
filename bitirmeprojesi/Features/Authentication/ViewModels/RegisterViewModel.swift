// Features/Authentication/ViewModels/RegisterViewModel.swift
import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
class RegisterViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var fullName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    
    @Published var userType: UserType = .customer
    
    // Tesisatçıya özel alanlar
    @Published var companyName = ""
    @Published var selectedExpertise: [Expertise] = []
    @Published var selectedServiceRegions: [ServiceRegion] = []
    @Published var bio = ""
    // TODO: Sertifika yükleme için değişkenler eklenecek (ProfileEditViewModel'deki gibi)
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var registrationSuccessful = false
    
    // MARK: - Services
    public let authService: AuthService
    private let firestoreService: FirestoreService
    
    // MARK: - Other Properties
    let allUserTypes: [UserType] = UserType.allCases
    let allExpertiseOptions: [Expertise] = Expertise.allCases
    let allServiceRegionOptions: [ServiceRegion] = ServiceRegion.allCases // YENİ: View'da seçim için

    init(authService: AuthService = .shared, firestoreService: FirestoreService = .shared) {
        self.authService = authService
        self.firestoreService = firestoreService
        print("RegisterViewModel initialized")
    }
    
    // MARK: - Public Methods
    
    func registerUser() {
        print("Register button tapped. Email: \(email), UserType: \(userType.rawValue)")
        guard validateInputs() else {
            return
        }
        
        isLoading = true
        errorMessage = nil
        registrationSuccessful = false
        
        Task {
            do {
                let authUser = try await authService.registerUser(withEmail: email, password: password)
                print("Kullanıcı Auth'a kaydedildi: \(authUser.uid)")
                
                var expertiseRawValues: [String]? = nil
                var serviceRegionsRawValues: [String]? = nil

                if userType == .plumber {
                    expertiseRawValues = selectedExpertise.map { $0.rawValue }
                    if !selectedServiceRegions.isEmpty { // Sadece boş değilse ata
                        serviceRegionsRawValues = selectedServiceRegions.map { $0.rawValue }
                    }
                }
                
                let newUser = User(
                    // id: nil, // @DocumentID varsa Firestore kendi set edecek
                    uid: authUser.uid,
                    email: email,
                    fullName: fullName,
                    userType: userType,
                    phoneNumber: nil,
                    profileImageUrl: nil,
                    // createdAt ve updatedAt User init içinde varsayılan Timestamp(date: Date()) alıyor
                    companyName: (userType == .plumber) ? (companyName.isEmpty ? nil : companyName) : nil,
                    expertise: expertiseRawValues,
                    serviceRegions: serviceRegionsRawValues, // DEĞİŞTİ: serviceCities yerine
                    bio: (userType == .plumber) ? (bio.isEmpty ? nil : bio) : nil,
                    certificateUrl: nil, // Sertifika bu adımda değilse
                    // averageRating, ratingCount User init'inde default değerlere sahip (0.0 ve 0)
                    isApproved: (userType == .plumber) ? false : nil,
                    isAvailable: (userType == .plumber) ? true : nil,
                    defaultAddress: nil
                )
                
                try await firestoreService.saveUser(user: newUser, uid: authUser.uid)
                print("Kullanıcı Firestore'a kaydedildi.")
                
                isLoading = false
                registrationSuccessful = true
                print("Kayıt işlemi başarıyla tamamlandı!")
                
            } catch {
                isLoading = false
                // Hata yönetimi (önceki gibi)
                if let specificAuthError = error as? AuthError { // Eğer AuthError tipindeyse
                    errorMessage = specificAuthError.localizedDescription
                } else { // Değilse, Firebase'den gelen genel bir hata olabilir
                    let nsError = error as NSError
                    if nsError.domain == AuthErrorDomain { // Firebase Auth Error Domain
                         if nsError.code == AuthErrorCode.emailAlreadyInUse.rawValue {
                            errorMessage = "Bu e-posta adresi zaten kullanılıyor."
                        } else if nsError.code == AuthErrorCode.weakPassword.rawValue {
                            errorMessage = "Şifre çok zayıf. En az 6 karakter olmalı."
                        } else if nsError.code == AuthErrorCode.invalidEmail.rawValue {
                            errorMessage = "Geçersiz e-posta formatı."
                        } else {
                            errorMessage = "Kayıt sırasında bir hata oluştu: \(error.localizedDescription)"
                        }
                    } else { // Firestore veya başka bir hata
                        errorMessage = "Kayıt sırasında bilinmeyen bir hata oluştu: \(error.localizedDescription)"
                    }
                }
                print("Kayıt Hatası: \(errorMessage ?? "Bilinmeyen Hata")")
                registrationSuccessful = false
            }
        }
    }
    
    // MARK: - Input Validation
    private func validateInputs() -> Bool {
        errorMessage = nil
        
        if fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "Lütfen adınızı ve soyadınızı girin."; return false
        }
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !isValidEmail(email) {
            errorMessage = "Lütfen geçerli bir e-posta adresi girin."; return false
        }
        if password.isEmpty {
            errorMessage = "Lütfen bir şifre girin."; return false
        }
        if password.count < 6 {
            errorMessage = "Şifre en az 6 karakter olmalıdır."; return false
        }
        if password != confirmPassword {
            errorMessage = "Şifreler eşleşmiyor."; return false
        }
        
        if userType == .plumber {
            if selectedExpertise.isEmpty {
                errorMessage = "Lütfen en az bir uzmanlık alanı seçin."; return false
            }
            if selectedServiceRegions.isEmpty { // YENİ: Hizmet bölgesi seçimi kontrolü
                errorMessage = "Lütfen en az bir hizmet bölgesi seçin."; return false
            }
        }
        return true
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }

    // MARK: - Selection Toggles (View'dan çağrılacak)
    func toggleExpertiseSelection(_ expertise: Expertise) {
        if selectedExpertise.contains(expertise) {
            selectedExpertise.removeAll { $0 == expertise }
        } else {
            selectedExpertise.append(expertise)
        }
    }

    func toggleServiceRegionSelection(_ region: ServiceRegion) { // YENİ
        if selectedServiceRegions.contains(region) {
            selectedServiceRegions.removeAll { $0 == region }
        } else {
            selectedServiceRegions.append(region)
        }
    }
}
