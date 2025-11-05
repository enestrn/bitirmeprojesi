// bitirmeprojesiApp.swift
import SwiftUI
import FirebaseCore
import FirebaseMessaging // FCM için import
import FirebaseFirestore // Firestore'a yazmak için import (updateFcmTokenInFirestore içinde)
import FirebaseAuth      // Mevcut kullanıcı UID'sini almak için import (updateFcmTokenInFirestore içinde)
import UserNotifications // Bildirimler için import

// MARK: - Notification Names (Uygulama genelinde erişilebilir olmalı)
extension Notification.Name {
    // Sohbet için bildirim adları
    static let navigateToChat = Notification.Name("navigateToChat")
    static let didReceiveNewMessageInChat = Notification.Name("didReceiveNewMessageInChat") // Uygulama açıkken yeni mesaj geldiğinde

    // Randevu için bildirim adları
    static let navigateToAppointment = Notification.Name("navigateToAppointment")
    static let didReceiveAppointmentUpdate = Notification.Name("didReceiveAppointmentUpdate") // Uygulama açıkken randevu güncellendiğinde
    
  
}

// MARK: - AppDelegate
class AppDelegate: NSObject, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        FirebaseApp.configure()
        print("AppDelegate: Firebase başarıyla yapılandırıldı!")

        // Bildirimler için delegate'i ayarla
        UNUserNotificationCenter.current().delegate = self
        
        // Firebase Messaging delegate'ini ayarla
        Messaging.messaging().delegate = self
        
        // Kullanıcıdan bildirim izni iste ve APNs'e kaydol
        requestNotificationAuthorizationAndRegister(for: application)
        
        return true
    }

    // MARK: - Bildirim İzinleri ve APNs Kaydı
    func requestNotificationAuthorizationAndRegister(for application: UIApplication) {
        let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
        UNUserNotificationCenter.current().requestAuthorization(
            options: authOptions,
            completionHandler: { granted, error in
                print("AppDelegate: Bildirim izni sonucu - Verildi: \(granted)")
                if let error = error {
                    print("AppDelegate HATA: Bildirim izni: \(error.localizedDescription)")
                }
                // İzin verildiyse (veya daha önce verilmişse), APNs'e kaydol
                if granted {
                    DispatchQueue.main.async {
                        print("AppDelegate: Bildirim izni var, APNs'e kaydolunuyor...")
                        application.registerForRemoteNotifications()
                    }
                }
            }
        )
    }

    // MARK: - Remote Notifications Delegate (APNs Token)
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        // APNs token'ını Data'dan String'e çevir (loglamak için)
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        let tokenString = tokenParts.joined()
        print("AppDelegate: APNs device token alındı (String): \(tokenString)")
        
        // APNs token'ını Firebase Messaging'e ilet
        Messaging.messaging().apnsToken = deviceToken
        print("AppDelegate: APNs token Firebase Messaging'e set edildi.")
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("AppDelegate HATA: Uzaktan bildirimlere kaydolunamadı (APNs): \(error.localizedDescription)")
    }
}

// MARK: - Firebase Messaging Delegate (FCM Token)
extension AppDelegate: MessagingDelegate {
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        print("AppDelegate: Firebase registration token (FCM Token) alındı/güncellendi: \(fcmToken ?? "Token yok veya alınamadı")")
        
        guard let token = fcmToken else {
            print("AppDelegate: FCM Token nil geldi, Firestore'a kaydedilemedi.")
            return
        }
        
        updateFcmTokenInFirestore(fcmToken: token)
    }
    
    /// FCM Token'ını Firestore'daki kullanıcı dokümanına kaydeder/günceller.
    private func updateFcmTokenInFirestore(fcmToken: String) {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("AppDelegate: FCM Token Firestore'a kaydedilemedi: Mevcut Auth kullanıcısı yok.")
            return
        }
        
        let userDataToUpdate: [String: Any] = [
            "fcmToken": fcmToken,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        Firestore.firestore().collection("users").document(userId).setData(userDataToUpdate, merge: true) { error in
            if let error = error {
                print("AppDelegate HATA: FCM Token Firestore'a kaydedilirken: \(error.localizedDescription)")
            } else {
                print("AppDelegate: FCM Token başarıyla Firestore'a kaydedildi/güncellendi. UserID: \(userId)")
            }
        }
    }
}

// MARK: - UNUserNotificationCenter Delegate (Bildirimleri Yönetme)
extension AppDelegate: UNUserNotificationCenterDelegate {
    
    // Uygulama foreground'dayken bildirim geldiğinde
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification,
                                    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
            let userInfo = notification.request.content.userInfo
            print("AppDelegate: Uygulama açıkken bildirim alındı (willPresent): UserInfo: \(userInfo)")
            
            
            if #available(iOS 14.0, *) {
                completionHandler([.badge])
            } else {
                
                completionHandler([.badge])
            }
            
            
            if let notificationType = userInfo["type"] as? String, notificationType == "newMessage" {
                if let chatId = userInfo["chatId"] as? String {
                    // ChatMessageView'ın bu bildirimi dinleyip mesajları yenilemesi gerekir.
                    NotificationCenter.default.post(name: .didReceiveNewMessageInChat,
                                                    object: nil,
                                                    userInfo: ["chatId": chatId, "messageData": userInfo]) // Tüm userInfo'yu da gönderebiliriz
                    print("AppDelegate: Yeni mesaj için lokal bildirim (didReceiveNewMessageInChat) post edildi. ChatId: \(chatId)")
                }
            }
            else if let notificationType = userInfo["type"] as? String, notificationType == "appointmentUpdate" {
                 if let appointmentId = userInfo["appointmentId"] as? String {
                     NotificationCenter.default.post(name: .didReceiveAppointmentUpdate,
                                                     object: nil,
                                                     userInfo: ["appointmentId": appointmentId, "appointmentData": userInfo])
                    print("AppDelegate: Randevu güncellemesi için lokal bildirim (didReceiveAppointmentUpdate) post edildi. AppointmentId: \(appointmentId)")
                 }
            }
        }

    // Kullanıcı bir bildirime tıkladığında
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        print("AppDelegate: Bildirime tıklandı (didReceive): UserInfo: \(userInfo)")
        
        // Bildirimdeki verilere göre yönlendirme
        if let chatId = userInfo["chatId"] as? String {
            print("AppDelegate: Bildirimden gelen chatId: \(chatId). Sohbet yönlendirmesi için NotificationCenter post ediliyor.")
            var navigationInfo: [AnyHashable: Any] = ["chatId": chatId]
            if let otherUserId = userInfo["otherUserId"] as? String { navigationInfo["otherUserId"] = otherUserId }
            if let otherUserName = userInfo["otherUserName"] as? String { navigationInfo["otherUserName"] = otherUserName }
            NotificationCenter.default.post(name: .navigateToChat, object: nil, userInfo: navigationInfo)
            
        } else if let appointmentId = userInfo["appointmentId"] as? String {
            print("AppDelegate: Bildirimden gelen appointmentId: \(appointmentId). Randevu yönlendirmesi için NotificationCenter post ediliyor.")
            NotificationCenter.default.post(name: .navigateToAppointment, object: nil, userInfo: ["appointmentId": appointmentId])
        }
        
        completionHandler()
    }
}

// MARK: - Ana Uygulama Yapısı
@main
struct bitirmeprojesiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var sessionManager = SessionManager()
    @State private var shouldShowMainContent = false // Başlangıçta ana içerik gösterilmeyecek
    @State private var showSplashScreen = true // Başlangıçta splash screen gösterilecek

    var body: some Scene {
           WindowGroup {
               ZStack {
                   if !shouldShowMainContent { // Ana içerik henüz gösterilmeyecekse splash'i göster
                       SplashScreenView(isActive: $shouldShowMainContent) // isActive true olunca splash kaybolur
                           .transition(.opacity.animation(.easeInOut(duration: 0.7)))
                   } else {
                       ContentView()
                           .environmentObject(sessionManager)
                           .transition(.opacity.animation(.easeInOut(duration: 0.7)))
                   }
               }
           }
       }
   }
            
