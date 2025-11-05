import Foundation
import Combine
import FirebaseFirestore

@MainActor
class ChatListViewModel: ObservableObject {
    @Published var chats: [Chat] = [] // Kullanıcının tüm sohbet oturumları
    @Published var isLoading = false
    @Published var errorMessage: String?
    

    private let chatService: ChatService
    private let sessionManager: SessionManager
    private var userChatsListenerRegistration: ListenerRegistration? // Listener'ı tutmak için
    private var cancellables = Set<AnyCancellable>()

    init(sessionManager: SessionManager, chatService: ChatService = .shared) {
        self.sessionManager = sessionManager
        self.chatService = chatService
        print("ChatListViewModel initialized")

        // Mevcut kullanıcı değiştiğinde veya ilk yüklendiğinde sohbetleri dinlemeye başla
        sessionManager.$currentUser
            .compactMap { $0 } // Sadece nil olmayan kullanıcılar için devam et
            .removeDuplicates { $0.uid == $1.uid } // Aynı kullanıcı için tekrar tekrar başlatma
            .sink { [weak self] user in
                print("ChatListViewModel: Current user changed to \(user.uid). Starting to listen for chats.")
                self?.listenForUserChats(userId: user.uid)
            }
            .store(in: &cancellables)
            
        // İlk yükleme (eğer init sırasında currentUser zaten doluysa)
        if let initialUserId = sessionManager.currentUser?.uid {
            listenForUserChats(userId: initialUserId)
        } else {
            // Eğer init sırasında kullanıcı yoksa, liste boş kalır, sink tetiklenince yüklenir.
            print("ChatListViewModel: No current user on init, waiting for SessionManager update.")
        }
    }

    deinit {
        chatService.removeUserChatsListener() // Listener'ı kaldır
        cancellables.forEach { $0.cancel() } // Combine subscriber'larını temizle
        print("ChatListViewModel deinitialized, chats listener and Combine subscribers removed.")
    }

    func listenForUserChats(userId: String) {
        userChatsListenerRegistration?.remove()
        
        isLoading = true
        errorMessage = nil
        
        userChatsListenerRegistration = chatService.listenForUserChats(userId: userId) { [weak self] result in
            guard let self = self else { return }

            
            switch result {
            case .success(let fetchedChats):
                self.chats = fetchedChats
                self.isLoading = false // Veri geldi veya boş, yükleme bitti.
                if fetchedChats.isEmpty {
                    print("ChatListViewModel: No chats found for user \(userId).")
                } else {
                    print("ChatListViewModel: \(fetchedChats.count) chats loaded/updated for user \(userId).")
                }
                for chat in fetchedChats {
                    print("Chat ID: \(chat.id ?? "N/A"), Unread Counts from Firestore: \(chat.unreadMessageCount ?? [:])") }

            case .failure(let error):
                self.errorMessage = "Sohbetleriniz yüklenirken bir hata oluştu."
                self.isLoading = false // Hata durumunda da yükleme bitti.
                print("HATA (Sohbet Listesi Dinleme - ViewModel): \(error.localizedDescription)")
            }
        }
    }
    
    /// Verilen Chat objesi için karşı tarafın bilgilerini (isim ve opsiyonel resim URL'si) döndürür.
    func getCounterpartyDetails(for chat: Chat) -> (name: String, profileImageUrl: String?)? {
        guard let currentUserId = sessionManager.currentUser?.uid else {
            print("Hata: Mevcut kullanıcı bulunamadı.")
            return nil
        }
        
        // Karşı tarafın UID'sini bul
        guard let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) else {
            print("Hata: Karşı taraf UID'si bulunamadı. Chat ID: \(chat.id ?? "N/A")")
            return nil
        }
        
        // Chat objesindeki participantNames ve participantProfileImageUrls map'lerini kullan
        let otherUserName = chat.participantNames[otherUserId] ?? "Bilinmeyen Kullanıcı"
        let otherUserProfileImageUrl = chat.participantProfileImageUrls?[otherUserId] ?? nil // Çift opsiyonel kontrolü
        
        return (otherUserName, otherUserProfileImageUrl)
    }
    
    func unreadMessageCount(for chat: Chat) -> Int {
        guard let currentUserId = sessionManager.currentUser?.uid else { return 0 }
        return chat.unreadMessageCount?[currentUserId] ?? 0
    }
    

    func getOtherUserObject(for chat: Chat) -> User? {
        guard let currentUserId = sessionManager.currentUser?.uid else { return nil }
        guard let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) else { return nil }
        
        let otherUserName = chat.participantNames[otherUserId] ?? "Bilinmeyen"
        let otherUserProfileUrl = chat.participantProfileImageUrls?[otherUserId] ?? nil
        
  
        return User(uid: otherUserId, email: "", fullName: otherUserName, userType: .customer, profileImageUrl: otherUserProfileUrl) // userType burada önemli değil, sadece isim ve resim için
    }
}
