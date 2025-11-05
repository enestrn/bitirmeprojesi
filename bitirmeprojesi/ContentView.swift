//
//  ContentView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import SwiftUI
import FirebaseFirestore // Firestore'u kullanmak için import et
import FirebaseCore    

struct ContentView: View {
    @EnvironmentObject var sessionManager: SessionManager // SessionManager'ı Environment'tan al

    var body: some View {
        Group {
            if sessionManager.isLoadingAuthState {
                // Oturum durumu yüklenirken bir yükleme ekranı göster
                LoadingView()
            } else if sessionManager.currentUserSession != nil {
                // Kullanıcı giriş yapmış (currentUserSession dolu).
                // sessionManager.currentUser nil olsa bile, MainAppView içindeki guard bunu yakalayacak.
                MainAppView()
            } else {
                // Kullanıcı giriş yapmamış
                LoginView()
            }
        }
    }
}

// Basit bir yükleme ekranı
struct LoadingView: View {
    var body: some View {
        VStack {
            ProgressView()
            Text("Yükleniyor...")
                .padding(.top)
        }
    }
}

// Giriş yapmış kullanıcılar için ana uygulama içeriğini temsil edecek View
struct MainAppView: View {
    @EnvironmentObject var sessionManager: SessionManager
    
    @State private var selectedTab: Tab = .home
    
    // ---- YENİ EKLENEN STATE ----
    @State private var canShowCriticalError = false
    // ---- YENİ EKLENEN STATE SONU ----

    enum Tab: String, CaseIterable, Identifiable {
        case home, appointments, messages, profile
        var id: String { self.rawValue }
    }
    
    var body: some View {
        guard let user = sessionManager.currentUser else {
            // ---- GECİKME MANTIĞI BURADA ----
            if canShowCriticalError {
                // 5 saniye geçti ve hala kullanıcı yoksa, kritik hatayı göster
                return AnyView(
                    VStack {
                        Text("Kritik Hata: Kullanıcı oturumu bulunamadı.\nLütfen uygulamayı yeniden başlatın veya tekrar giriş yapın.")
                            .multilineTextAlignment(.center)
                            .padding()
                        Button("Giriş Ekranına Dön") {
                            sessionManager.signOut()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemBackground))
                )
            } else {
                // 5 saniye dolana kadar veya kullanıcı gelene kadar bir yükleme göstergesi
                return AnyView(
                    VStack {
                        Spacer()
                        ProgressView("Oturum doğrulanıyor...")
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        
                        if !canShowCriticalError { // Zamanlayıcıyı sadece hata henüz gösterilmiyorsa başlat
                            print("MainAppView (guard): Kullanıcı nil, kritik hata için zamanlayıcı başlatılıyor.")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                                // 5 saniye sonra, eğer hala kullanıcı yoksa ve hata zaten gösterilmiyorsa
                                if sessionManager.currentUser == nil && !self.canShowCriticalError {
                                    print("MainAppView (guard): 5 saniye geçti, kullanıcı hala nil. canShowCriticalError true yapılıyor.")
                                    self.canShowCriticalError = true
                                }
                            }
                        }
                    }
                    
                )
            }
        }
        
        
        return AnyView(
            TabView(selection: $selectedTab) {
                homeTabView(for: user)
                    .tabItem {
                        Label(user.userType == .customer ? "Ana Sayfa" : "Panel",
                              systemImage: user.userType == .customer ? "house.fill" : "list.bullet.clipboard.fill")
                    }
                    .tag(Tab.home)
                
                // Randevular Sekmesi
                AppointmentsListView(sessionManager: sessionManager) // Bu View kendi NavigationView'ını içermeli
                    .tabItem {
                        Label("Randevular", systemImage: "calendar")
                    }
                    .tag(Tab.appointments)
                
                // Mesajlar Sekmesi
                ChatListView(sessionManager: sessionManager) // sessionManager'ı init ile ver
                    .tabItem { Label("Mesajlar", systemImage: "message.fill") }
                    .tag(Tab.messages)
                
                // Profil Sekmesi
                ProfileView() // Bu View kendi NavigationView'ını içermeli
                    .tabItem {
                        Label("Profil", systemImage: "person.crop.circle.fill")
                    }
                    .tag(Tab.profile)
            }
        ) // GENERIC PARAMETER HATASI DEVAM EDERSE BU SATIRI GERİ EKLE (AnyView kapanışı)
    }

    // Ana sayfa sekmesinin içeriğini oluşturan yardımcı @ViewBuilder fonksiyonu
    @ViewBuilder
    private func homeTabView(for user: User) -> some View {
        if user.userType == .customer {
            CustomerHomeView() // CustomerHomeView kendi NavigationView'ını içermeli
        } else { // if user.userType == .plumber (veya sadece else)
            PlumberHomeView(sessionManager: sessionManager) // Fazladan parantez yok
        }
    }
}

// MARK: - Preview
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        // Müşteri için Preview
        let mockCustomerSession = SessionManager()
        let customerUser = User(uid: "customer123", email: "customer@example.com", fullName: "Müşteri Enes", userType: .customer)
        mockCustomerSession.currentUser = customerUser
        mockCustomerSession.isLoadingAuthState = false
        
        // Tesisatçı için Preview
        let mockPlumberSession = SessionManager()
        let plumberUser = User(uid: "plumber123", email: "plumber@example.com", fullName: "Tesisatçı Ali", userType: .plumber, expertise: ["water", "gas"], isApproved: true)
        mockPlumberSession.currentUser = plumberUser
        mockPlumberSession.isLoadingAuthState = false

        // Giriş yapılmamış durum
        let mockLoggedOutSession = SessionManager()
        mockLoggedOutSession.currentUser = nil
        mockLoggedOutSession.isLoadingAuthState = false
        
        // Yükleniyor durumu
        let mockLoadingSession = SessionManager()
        mockLoadingSession.isLoadingAuthState = true

        return Group {
            ContentView()
                .environmentObject(mockCustomerSession)
                .previewDisplayName("Müşteri Girişli")

            ContentView()
                .environmentObject(mockPlumberSession)
                .previewDisplayName("Tesisatçı Girişli")

            ContentView()
                .environmentObject(mockLoggedOutSession)
                .previewDisplayName("Giriş Yapılmamış")
            
            ContentView()
                .environmentObject(mockLoadingSession)
                .previewDisplayName("Yükleniyor")
        }
    }
}


