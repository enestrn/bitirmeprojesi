// Features/Authentication/ViewModels/LoginViewModel.swift
import Foundation
import Combine
import FirebaseAuth // FirebaseAuth hata kodları için

@MainActor
class LoginViewModel: ObservableObject {
    
    // MARK: - Published Properties for Login
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String? // Ana giriş formu için hata mesajı
    @Published var loginSuccessful = false
    @Published var loggedInUser: User?
    
    // MARK: - Published Properties for Password Reset
    @Published var passwordResetEmailInput = "" // Alert'teki TextField için
    @Published var showingPasswordResetAlert = false
    // Alert'in başlığını ve mesajını dinamik olarak değiştirmek için:
    @Published var passwordResetAlertTitle: String = "Şifre Sıfırlama"
    @Published var passwordResetAlertMessage: String = "Şifrenizi sıfırlamak için kayıtlı e-posta adresinizi girin. Size bir sıfırlama bağlantısı göndereceğiz."
    @Published var isSendingPasswordResetEmail = false // Sıfırlama e-postası gönderilirken yükleme durumu

    // MARK: - Services
    public let authService: AuthService // public kalabilir
    private let firestoreService: FirestoreService
    
    init(authService: AuthService = .shared, firestoreService: FirestoreService = .shared) {
        self.authService = authService
        self.firestoreService = firestoreService
        print("LoginViewModel initialized")
    }
    
    // MARK: - Login Method
    func loginUser() {
        print("Login button tapped. Email: \(email)")
        guard validateLoginInputs() else { return } // Giriş için ayrı bir doğrulama
        
        isLoading = true
        errorMessage = nil // Ana giriş hata mesajını temizle
        loginSuccessful = false
        loggedInUser = nil
        
        Task {
            do {
                let authUser = try await authService.signIn(withEmail: email, password: password)
                print("Kullanıcı Auth ile giriş yaptı: \(authUser.uid)")
                
                if let userFromDb = try? await firestoreService.fetchUser(uid: authUser.uid) {
                    self.loggedInUser = userFromDb
                    print("Kullanıcı Firestore'dan çekildi: \(userFromDb.fullName), Type: \(userFromDb.userType.rawValue)")
                } else {
                    print("UYARI: Kullanıcı Auth'ta var ama Firestore'da bulunamadı. UID: \(authUser.uid)")

                }
                
                isLoading = false
                loginSuccessful = true // Bu, View'da yönlendirmeyi tetikleyecek
                print("Giriş işlemi başarıyla tamamlandı!")
                
            } catch {
                isLoading = false
                let nsError = error as NSError
                if nsError.domain == AuthErrorDomain { // Firebase Auth hataları
                    if nsError.code == AuthErrorCode.userNotFound.rawValue ||
                       nsError.code == AuthErrorCode.invalidEmail.rawValue {
                        errorMessage = "Bu e-posta adresine kayıtlı kullanıcı bulunamadı veya e-posta geçersiz."
                    } else if nsError.code == AuthErrorCode.wrongPassword.rawValue {
                        errorMessage = "Hatalı şifre."
                    } else {
                        errorMessage = "Giriş sırasında bir hata oluştu: \(error.localizedDescription)"
                    }
                } else { // Diğer hatalar
                    errorMessage = "Giriş sırasında bilinmeyen bir hata oluştu: \(error.localizedDescription)"
                }
                print("Giriş Hatası: \(errorMessage ?? "Bilinmeyen Hata")")
            }
        }
    }
    
    // MARK: - Password Reset Methods
    func triggerPasswordResetAlert() {
        self.passwordResetEmailInput = "" // Alert açıldığında TextField boş olsun
        self.passwordResetAlertTitle = "Şifre Sıfırlama" // Başlığı varsayılana döndür
        self.passwordResetAlertMessage = "Şifrenizi sıfırlamak için kayıtlı e-posta adresinizi girin. Size bir sıfırlama bağlantısı göndereceğiz." // Mesajı varsayılana döndür
        self.errorMessage = nil // Ana giriş formundaki hatayı temizle
        self.showingPasswordResetAlert = true
    }
        
    func sendPasswordResetEmailAction() { // Alert'teki "Gönder" butonu için
        guard !passwordResetEmailInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              isValidEmail(passwordResetEmailInput) else {
            self.passwordResetAlertTitle = "Hata"
            self.passwordResetAlertMessage = "Lütfen geçerli bir e-posta adresi girin."
            // showingPasswordResetAlert zaten true olduğu için Alert güncellenir.
            return
        }
            
        isSendingPasswordResetEmail = true


        Task {
            do {
                try await authService.sendPasswordReset(forEmail: passwordResetEmailInput)
                self.passwordResetAlertTitle = "E-posta Gönderildi"
                self.passwordResetAlertMessage = "\(passwordResetEmailInput) adresine şifre sıfırlama bağlantısı gönderildi. Lütfen e-postanızı kontrol edin."
                // Başarılı olunca Alert'i kapatmayalım, kullanıcı "Tamam"a bassın.
            } catch {
                let nsError = error as NSError
                self.passwordResetAlertTitle = "Gönderim Başarısız"
                if nsError.domain == AuthErrorDomain {
                    if nsError.code == AuthErrorCode.userNotFound.rawValue {
                        self.passwordResetAlertMessage = "Bu e-posta adresine kayıtlı bir kullanıcı bulunamadı."
                    } else if nsError.code == AuthErrorCode.invalidEmail.rawValue {
                        self.passwordResetAlertMessage = "Geçersiz e-posta formatı."
                    } else {
                        // Diğer Firebase Auth hataları
                        self.passwordResetAlertMessage = "Şifre sıfırlama e-postası gönderilemedi: \(error.localizedDescription)"
                    }
                } else {
                    // Diğer (network vb.) hatalar
                    self.passwordResetAlertMessage = "Bilinmeyen bir hata oluştu: \(error.localizedDescription)"
                }
                print("Şifre Sıfırlama Hatası: \(self.passwordResetAlertMessage)")
            }
            self.isSendingPasswordResetEmail = false
        }
    }
    
    // MARK: - Input Validation
    private func validateLoginInputs() -> Bool { // Giriş için doğrulama
        errorMessage = nil // Ana hata mesajını temizle
        
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !isValidEmail(email) {
            errorMessage = "Lütfen geçerli bir e-posta adresi girin."; return false
        }
        if password.isEmpty {
            errorMessage = "Lütfen şifrenizi girin."; return false
        }
        return true
    }
    
    private func isValidEmail(_ emailString: String) -> Bool { // Parametre adını değiştirdim
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: emailString)
    }
}
