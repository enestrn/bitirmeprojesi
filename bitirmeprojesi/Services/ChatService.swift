// Services/ChatService.swift
import Foundation
import FirebaseFirestore

enum ChatServiceError: Error, LocalizedError {
    case failedToGetUsersForChatId
    case failedToSendMessage(Error?)
    case failedToUpdateChatDocument(Error?)
    case failedToFetchMessages(Error?)
    case failedToFetchChats(Error?)
    case failedToCreateOrGetChat(Error?)
    case unknownError

    var errorDescription: String? {
        switch self {
        case .failedToGetUsersForChatId: return "Sohbet ID'si için kullanıcılar bulunamadı."
        case .failedToSendMessage(let err): return "Mesaj gönderilemedi: \(err?.localizedDescription ?? "Bilinmeyen hata")"
        case .failedToUpdateChatDocument(let err): return "Sohbet bilgileri güncellenemedi: \(err?.localizedDescription ?? "Bilinmeyen hata")"
        case .failedToFetchMessages(let err): return "Mesajlar çekilemedi: \(err?.localizedDescription ?? "Bilinmeyen hata")"
        case .failedToFetchChats(let err): return "Sohbetler çekilemedi: \(err?.localizedDescription ?? "Bilinmeyen hata")"
        case .failedToCreateOrGetChat(let err): return "Sohbet oluşturulurken veya alınırken hata: \(err?.localizedDescription ?? "Bilinmeyen hata")"
        case .unknownError: return "Bilinmeyen bir sohbet hatası oluştu."
        }
    }
}

class ChatService {
    static let shared = ChatService()
    private let db = Firestore.firestore()
    
    private var messagesListener: ListenerRegistration?
    private var chatDocumentListener: ListenerRegistration?
    private var userChatsListener: ListenerRegistration?

    private init() {}

    // MARK: - Chat ID Generation
    func generateChatId(forUser1 uid1: String, user2 uid2: String) -> String {
        return uid1 < uid2 ? "\(uid1)_\(uid2)" : "\(uid2)_\(uid1)"
    }

    // MARK: - Get or Create Chat
    func getOrCreateChat(withUser1 user1: User, user2: User) async throws -> String {
        let chatId = generateChatId(forUser1: user1.uid, user2: user2.uid)
        let chatDocumentRef = db.collection("chats").document(chatId)
        print("ChatService: Getting or creating chat for chatId: \(chatId) between \(user1.fullName) and \(user2.fullName)")

        do {
            let documentSnapshot = try await chatDocumentRef.getDocument()
            
            let participantNamesMap = [user1.uid: user1.fullName, user2.uid: user2.fullName]
            var profileImageUrlsForUpdate: [String: String?] = [:]
            if let url1 = user1.profileImageUrl, !url1.isEmpty { profileImageUrlsForUpdate[user1.uid] = url1 }
            if let url2 = user2.profileImageUrl, !url2.isEmpty { profileImageUrlsForUpdate[user2.uid] = url2 }

            if documentSnapshot.exists {
                print("ChatService: Existing chat found. Updating participant info for \(chatId).")
                var dataToUpdate: [String: Any] = [
                    "participantNames": participantNamesMap,
                    "updatedAt": FieldValue.serverTimestamp()
                ]
                
                

                var finalProfileUrlsForUpdate: [String: Any] = [:]
                if let url1 = user1.profileImageUrl, !url1.isEmpty { finalProfileUrlsForUpdate[user1.uid] = url1 } else { finalProfileUrlsForUpdate[user1.uid] = FieldValue.delete() }
                if let url2 = user2.profileImageUrl, !url2.isEmpty { finalProfileUrlsForUpdate[user2.uid] = url2 } else { finalProfileUrlsForUpdate[user2.uid] = FieldValue.delete() }
                
                dataToUpdate["participantProfileImageUrls"] = finalProfileUrlsForUpdate

                try await chatDocumentRef.setData(dataToUpdate, merge: true)
                print("ChatService: Participant info potentially updated for existing chat \(chatId).")
                return chatId
            } else {
                print("ChatService: No existing chat found. Creating new chat with id: \(chatId)")
                let participantIds = [user1.uid, user2.uid].sorted()
                let now = Timestamp(date: Date())
                
                var newChatData: [String: Any] = [
                    "participantIds": participantIds,
                    "participantNames": participantNamesMap,
                    "lastMessageText": NSNull(),
                    "lastMessageSenderId": NSNull(),
                    "lastMessageTimestamp": NSNull(),
                    "lastReadTimestampByParticipant": [user1.uid: now, user2.uid: now],
                    "unreadMessageCount": [user1.uid: 0, user2.uid: 0],
                    "createdAt": now,
                    "updatedAt": now
                ]
                if !profileImageUrlsForUpdate.isEmpty {
                    newChatData["participantProfileImageUrls"] = profileImageUrlsForUpdate
                }
                

                try await chatDocumentRef.setData(newChatData)
                print("ChatService: New chat document created with id: \(chatId)")
                return chatId
            }
        } catch {
            print("ChatService HATA (getOrCreateChat): \(error.localizedDescription)")
            throw ChatServiceError.failedToCreateOrGetChat(error)
        }
    }

    // MARK: - Send Message (Explicit map update for unreadMessageCount)
    func sendMessage(chatId: String, sender: User, receiver: User, text: String) async throws {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        let currentTimestamp = Timestamp(date: Date())
        let message = Message(
            senderId: sender.uid,
            receiverId: receiver.uid, // Bu alan Message modelinde vardı
            text: text,
            timestamp: currentTimestamp
        )

        // 1. Mesajı messages alt koleksiyonuna ekle
        let messageCollectionRef = db.collection("chats").document(chatId).collection("messages")
        do {
            _ = try messageCollectionRef.addDocument(from: message)
            print("ChatService: Mesaj başarıyla gönderildi ve messages koleksiyonuna eklendi.")
        } catch {
            throw ChatServiceError.failedToSendMessage(error)
        }

        // 2. Ana chat dökümanını güncelle
        let chatDocumentRef = db.collection("chats").document(chatId)
        
        var existingUnreadCounts: [String: Int] = [:] // Başlangıçta boş
        var existingLastReadTimestamps: [String: Timestamp] = [:]
        var finalParticipantIds = [sender.uid, receiver.uid].sorted() // Varsayılan
        var finalParticipantNames = [sender.uid: sender.fullName, receiver.uid: receiver.fullName] // Varsayılan
        var finalProfileImageUrls: [String: String?] = [:] // String? olmalı

        // Mevcut chat dokümanını oku (eğer varsa)
        do {
            let docSnapshot = try await chatDocumentRef.getDocument()
            if docSnapshot.exists, let chat = try? docSnapshot.data(as: Chat.self) {
                existingUnreadCounts = chat.unreadMessageCount ?? [:] // Nil ise boş map
                existingLastReadTimestamps = chat.lastReadTimestampByParticipant ?? [:] // Nil ise boş map
                finalParticipantIds = chat.participantIds // Firestore'dan geleni kullan
                finalParticipantNames = chat.participantNames // Firestore'dan geleni kullan
                finalProfileImageUrls = chat.participantProfileImageUrls ?? [:] // Firestore'dan geleni kullan
                print("ChatService: sendMessage - Existing chat data loaded for update.")
            } else {
                print("ChatService Uyarı: sendMessage içinde mevcut chat dokümanı bulunamadı. getOrCreateChat bunu oluşturmuş olmalıydı.")
                
                 if let urlS = sender.profileImageUrl, !urlS.isEmpty { finalProfileImageUrls[sender.uid] = urlS }
                 if let urlR = receiver.profileImageUrl, !urlR.isEmpty { finalProfileImageUrls[receiver.uid] = urlR }
            }
        } catch {
            print("ChatService HATA: sendMessage içinde mevcut chat dokümanı okunurken: \(error.localizedDescription)")
            
            if let urlS = sender.profileImageUrl, !urlS.isEmpty { finalProfileImageUrls[sender.uid] = urlS }
            if let urlR = receiver.profileImageUrl, !urlR.isEmpty { finalProfileImageUrls[receiver.uid] = urlR }
        }
        
        // Alıcının okunmamış mesaj sayısını artır
        let currentReceiverUnreadCount = existingUnreadCounts[receiver.uid] ?? 0
        existingUnreadCounts[receiver.uid] = currentReceiverUnreadCount + 1
        
        // Gönderenin son okuma zamanını güncelle
        existingLastReadTimestamps[sender.uid] = currentTimestamp

        // Güncellenecek tam veriyi oluştur
        var chatDataToUpdate: [String: Any] = [
            "participantIds": finalParticipantIds,
            "participantNames": finalParticipantNames,
            // participantProfileImageUrls map'i sadece doluysa veya belirli bir mantıkla ekle
            "lastMessageText": message.text,
            "lastMessageSenderId": message.senderId,
            "lastMessageTimestamp": message.timestamp,
            "lastReadTimestampByParticipant": existingLastReadTimestamps, // Güncellenmiş tüm map
            "unreadMessageCount": existingUnreadCounts, // Güncellenmiş tüm map
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        
        var profileUrlsToSave: [String: Any] = [:]
        if let urlS = sender.profileImageUrl, !urlS.isEmpty { profileUrlsToSave[sender.uid] = urlS } else { profileUrlsToSave[sender.uid] = FieldValue.delete() }
        if let urlR = receiver.profileImageUrl, !urlR.isEmpty { profileUrlsToSave[receiver.uid] = urlR } else { profileUrlsToSave[receiver.uid] = FieldValue.delete() }
        chatDataToUpdate["participantProfileImageUrls"] = profileUrlsToSave
        
        print("ChatService: Updating chat document \(chatId) with (explicit map update) data: \(chatDataToUpdate)")

        do {
            try await chatDocumentRef.setData(chatDataToUpdate, merge: true)
            print("ChatService: Chat dökümanı (sendMessage) başarıyla güncellendi.")
        } catch {
            throw ChatServiceError.failedToUpdateChatDocument(error)
        }
    }

    // MARK: - Listen for Messages
    func listenForMessages(chatId: String, completion: @escaping (Result<[Message], ChatServiceError>) -> Void) -> ListenerRegistration? {
        messagesListener?.remove()
        let query = db.collection("chats").document(chatId).collection("messages").order(by: "timestamp", descending: false)
        messagesListener = query.addSnapshotListener { snapshot, error in
            if let error = error { completion(.failure(.failedToFetchMessages(error))); return }
            guard let docs = snapshot?.documents else { completion(.success([])); return }
            let messages = docs.compactMap { try? $0.data(as: Message.self) }
            completion(.success(messages))
        }
        return messagesListener
    }
    
    func removeMessagesListener() {
        messagesListener?.remove(); messagesListener = nil; print("ChatService: Messages listener removed.")
    }

    // MARK: - Update Last Read Timestamp
    func updateUserLastReadTimestamp(chatId: String, forUserId readerId: String) async throws {
        let chatRef = db.collection("chats").document(chatId)
        let dataToUpdate: [String: Any] = [
            "lastReadTimestampByParticipant.\(readerId)": Timestamp(date: Date()),
            "unreadMessageCount.\(readerId)": FieldValue.delete(),
            "updatedAt": FieldValue.serverTimestamp()
        ]
        do {
            try await chatRef.updateData(dataToUpdate)
            print("ChatService: Chat \(chatId) için \(readerId)'nin lastReadTimestamp'i güncellendi ve unread count silindi.")
        }
        catch {
            if let nsError = error as NSError?, nsError.code == FirestoreErrorCode.notFound.rawValue {
                print("ChatService: updateUserLastReadTimestamp - Chat document \(chatId) not found. Skipping update.")
                return
            }
            print("ChatService HATA: LastReadTimestamp güncellenirken: \(error.localizedDescription)")
            throw ChatServiceError.failedToUpdateChatDocument(error)
        }
    }
    
    // MARK: - Listen for Chat Document
    func listenForChatDocument(chatId: String, completion: @escaping (Result<Chat?, ChatServiceError>) -> Void) -> ListenerRegistration? {
        chatDocumentListener?.remove()
        let docRef = db.collection("chats").document(chatId)
        chatDocumentListener = docRef.addSnapshotListener { snapshot, error in
            if let error = error { completion(.failure(.failedToFetchChats(error))); return }
            guard let doc = snapshot else { completion(.success(nil)); return }
            if doc.exists {
                do { completion(.success(try doc.data(as: Chat.self))) }
                catch { print("ChatService HATA: Chat dokümanı decode: \(error)"); completion(.failure(.unknownError)) }
            } else {
                completion(.success(nil))
            }
        }
        return chatDocumentListener
    }

    func removeChatDocumentListener() {
        chatDocumentListener?.remove(); chatDocumentListener = nil; print("ChatService: Chat document listener removed.")
    }
    
    // MARK: - Listen for User's Chats
    func listenForUserChats(userId: String, completion: @escaping (Result<[Chat], ChatServiceError>) -> Void) -> ListenerRegistration? {
        userChatsListener?.remove()
        let query = db.collection("chats").whereField("participantIds", arrayContains: userId).order(by: "lastMessageTimestamp", descending: true)
        userChatsListener = query.addSnapshotListener { snapshot, error in
            if let error = error { completion(.failure(.failedToFetchChats(error))); return }
            guard let docs = snapshot?.documents else { completion(.success([])); return }
            let chats = docs.compactMap { try? $0.data(as: Chat.self) }
            completion(.success(chats))
        }
        return userChatsListener
    }

    func removeUserChatsListener() {
        userChatsListener?.remove(); userChatsListener = nil; print("ChatService: User chats listener removed.")
    }
}
