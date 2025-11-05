//
//  AuthService.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import Foundation
import FirebaseAuth // Firebase Authentication için

class AuthService {
    
    static let shared = AuthService() // Singleton instance (isteğe bağlı, dependency injection da kullanılabilir)
    private let auth = Auth.auth() // Firebase Auth referansı
    
    private init() {} // Singleton için private initializer
    
    // MARK: - Properties
    
    /// Mevcut giriş yapmış kullanıcının Firebase User objesini döndürür.
    var currentUser: FirebaseAuth.User? {
        return auth.currentUser
    }
    
    /// Mevcut giriş yapmış kullanıcının UID'sini döndürür.
    var currentUserID: String? {
        return auth.currentUser?.uid
    }
    
    /// Kullanıcının giriş yapıp yapmadığını kontrol eder.
    var isSignedIn: Bool {
        return auth.currentUser != nil
    }

    // MARK: - Registration
    
    /// Yeni bir kullanıcıyı e-posta ve şifre ile kaydeder.
    /// Başarılı olursa Firebase User objesini, olmazsa AuthError döndürür.
    func registerUser(withEmail email: String, password pws: String) async throws -> FirebaseAuth.User {
        do {
            let authResult = try await auth.createUser(withEmail: email, password: pws)
            return authResult.user
        } catch {
           
            print("AuthService - Kayıt Hatası: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Sign In
    
    /// Kullanıcıyı e-posta ve şifre ile giriş yaptırır.
    /// Başarılı olursa Firebase User objesini, olmazsa AuthError döndürür.
    func signIn(withEmail email: String, password pws: String) async throws -> FirebaseAuth.User {
        do {
            let authResult = try await auth.signIn(withEmail: email, password: pws)
            return authResult.user
        } catch {
            print("AuthService - Giriş Hatası: \(error.localizedDescription)")
            throw error // Veya AuthError.mapFirebaseError(error)
        }
    }
    
    // MARK: - Sign Out
    
    /// Mevcut kullanıcının oturumunu kapatır.
    func signOut() throws {
        do {
            try auth.signOut()
            print("AuthService - Oturum başarıyla kapatıldı.")
        } catch {
            print("AuthService - Oturum kapatılırken hata: \(error.localizedDescription)")
            throw error // Veya AuthError.mapFirebaseError(error)
        }
    }
    
    // MARK: - Password Reset
        
        /// Belirtilen e-posta adresine şifre sıfırlama bağlantısı gönderir.
        func sendPasswordReset(forEmail email: String) async throws {
            print("AuthService: Şifre sıfırlama e-postası gönderiliyor: \(email)")
            do {
                try await auth.sendPasswordReset(withEmail: email)
                print("AuthService: Şifre sıfırlama e-postası başarıyla gönderildi: \(email)")
            } catch {
                print("AuthService HATA: Şifre sıfırlama e-postası gönderilirken: \(error.localizedDescription)")
                throw error
            }
        }
    
    // TODO: Telefonla doğrulama, diğer sosyal medya girişleri gibi özellikler buraya eklenebilir.
}
