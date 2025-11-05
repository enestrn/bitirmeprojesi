//
//  SessionManager.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//

// Core/Authentication/SessionManager.swift
import Foundation
import Combine // ObservableObject ve @Published için
import FirebaseAuth // Auth state değişikliklerini dinlemek için

@MainActor // @Published değişkenlerini UI thread'inde güncellemek için
class SessionManager: ObservableObject {
    
    // MARK: - Published Properties
    @Published var currentUserSession: FirebaseAuth.User? // Firebase'den gelen Auth kullanıcısı
    @Published var currentUser: User?
    @Published var isLoadingAuthState = true
    
    // MARK: - Services
    private let authService: AuthService
    private let firestoreService: FirestoreService
    
    private var cancellables = Set<AnyCancellable>() // Combine subscriber'larını tutmak için
    private var authStateHandle: AuthStateDidChangeListenerHandle?

    init(authService: AuthService = .shared, firestoreService: FirestoreService = .shared) {
        self.authService = authService
        self.firestoreService = firestoreService
        print("SessionManager initialized")
        
        setupAuthStateListener()
    }
    
    deinit {
        // Listener'ı temizle
        if let handle = authStateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
            print("SessionManager: AuthStateDidChangeListener removed.")
        }
    }
    
    private func setupAuthStateListener() {
        print("SessionManager: Setting up AuthStateDidChangeListener...")
        isLoadingAuthState = true // Listener başlarken yükleme durumunu true yap
        // Firebase Auth'un oturum durumu değişikliklerini dinle
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] (auth, user) in
            guard let self = self else { return }
            
            print("SessionManager: Auth state changed. Firebase User: \(user?.uid ?? "nil")")
            self.currentUserSession = user // Firebase Auth kullanıcısını güncelle
            
            if let firebaseUser = user {
                // Kullanıcı giriş yapmış, Firestore'dan User modelini çek
                Task {
                    do {
                        self.currentUser = try await self.firestoreService.fetchUser(uid: firebaseUser.uid)
                        if self.currentUser != nil {
                            print("SessionManager: Firestore user fetched for UID: \(firebaseUser.uid)")
                        } else {
                            print("SessionManager WARN: Firestore user NOT FOUND for UID: \(firebaseUser.uid). Auth user exists.")
                        }
                        self.isLoadingAuthState = false // Yükleme bitti
                    } catch {
                        print("SessionManager ERROR: Failed to fetch Firestore user: \(error.localizedDescription)")
                        self.currentUser = nil // Hata durumunda Firestore kullanıcısını temizle
                        self.isLoadingAuthState = false // Yükleme bitti (hata ile)
                    }
                }
            } else {
                // Kullanıcı çıkış yapmış veya hiç giriş yapmamış
                self.currentUser = nil // Firestore kullanıcısını temizle
                self.isLoadingAuthState = false // Yükleme bitti
                print("SessionManager: No authenticated user. currentUser set to nil.")
            }
        }
    }
    
    // ViewModel'lerden çağrılacak çıkış yapma fonksiyonu
    func signOut() {
        Task {
            do {
                try authService.signOut()
                // AuthStateDidChangeListener bunu otomatik olarak yakalayacak ve
                // currentUserSession ile currentUser'ı nil yapacak.
                print("SessionManager: Sign out successful via AuthService.")
            } catch {
                print("SessionManager ERROR: Failed to sign out: \(error.localizedDescription)")
                // Burada UI'a bir hata mesajı göstermek için @Published bir değişken set edilebilir.
            }
        }
    }
}
