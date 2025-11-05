//
//  AuthError.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import Foundation

enum AuthError: Error, LocalizedError {
    case noCurrentUser
    case weakPassword
    case invalidEmail
    case emailAlreadyInUse
    case userNotFound
    case wrongPassword
    case unknown(Error) // Diğer Firebase hatalarını yakalamak için

    var errorDescription: String? {
        switch self {
        case .noCurrentUser:
            return "Oturum açmış kullanıcı bulunamadı."
        case .weakPassword:
            return "Şifre zayıf. Lütfen daha güçlü bir şifre seçin (en az 6 karakter)."
        case .invalidEmail:
            return "Geçersiz e-posta formatı."
        case .emailAlreadyInUse:
            return "Bu e-posta adresi zaten kayıtlı."
        case .userNotFound:
            return "Bu e-posta adresine kayıtlı kullanıcı bulunamadı."
        case .wrongPassword:
            return "Hatalı şifre."
        case .unknown(let error):
            return error.localizedDescription
        }
    }

    // Firebase'den gelen Error'u kendi AuthError tipimize çevirmek için yardımcı fonksiyon
    static func mapFirebaseError(_ error: Error) -> AuthError {
        if error.localizedDescription.contains("weak password") {
            return .weakPassword
        } else if error.localizedDescription.contains("email address is badly formatted") {
            return .invalidEmail
        } else if error.localizedDescription.contains("email address is already in use") {
            return .emailAlreadyInUse
        } 
        return .unknown(error)
    }
}
