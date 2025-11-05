//
//  ChatMessageViewModel.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
class ChatMessageViewModel: ObservableObject {

    @Published var messages: [Message] = []
    @Published var newMessageText: String = ""
    @Published var isLoadingMessages = false // Sadece mesajlar için
    @Published var chatSession: Chat?       // Chat dokümanını tutmak için
    @Published var isLoadingChatSession = false // Chat session yüklenirken
    @Published var errorMessage: String?

    let chatId: String
    let currentUser: User
    let otherUser: User

    private let chatService: ChatService
    private var messagesListenerRegistration: ListenerRegistration?
    private var chatSessionListenerRegistration: ListenerRegistration? // Chat dokümanını dinlemek için

    init(chatId: String, currentUser: User, otherUser: User, chatService: ChatService = .shared) {
        self.chatId = chatId
        self.currentUser = currentUser
        self.otherUser = otherUser
        self.chatService = chatService
        print("ChatMessageViewModel initialized for chatId: \(chatId)")
        
        listenForMessages()
        listenForChatSessionUpdates() // Chat'i dinle
        updateCurrentUserLastReadTimestamp() // Sohbet açıldığında okundu olarak işaretle
    }

    deinit {
        chatService.removeMessagesListener()
        chatService.removeChatDocumentListener() // YENİ: Chat listener'ını da ChatService üzerinden kaldır
        print("ChatMessageViewModel deinitialized for chatId: \(chatId)")
    }

    func listenForMessages() {
        isLoadingMessages = true
        errorMessage = nil
        messagesListenerRegistration = chatService.listenForMessages(chatId: chatId) { [weak self] result in
            guard let self = self else { return }
            self.isLoadingMessages = false // Her durumda false yap
            switch result {
            case .success(let fetchedMessages):
                self.messages = fetchedMessages
                // ScrollView en alta kaydırılacak (View tarafında)
            case .failure(let error):
                self.errorMessage = "Mesajlar yüklenirken hata: \(error.localizedDescription)"
            }
        }
    }
    
    /// Sohbet oturumundaki değişiklikleri (özellikle diğer kullanıcının okuma bilgisi) dinler.
    private func listenForChatSessionUpdates() {
        isLoadingChatSession = true
        chatSessionListenerRegistration = chatService.listenForChatDocument(chatId: chatId) { [weak self] result in
            guard let self = self else { return }
            self.isLoadingChatSession = false // Her durumda false yap
            switch result {
            case .success(let chat):
                self.chatSession = chat
                if chat == nil {
                    print("ChatMessageViewModel: Dinlenen chat dokümanı bulunamadı veya silindi.")
                } else {
                    print("ChatMessageViewModel: Chat session güncellendi. Diğer kullanıcının son okuma zamanı: \(self.chatSession?.lastReadTimestampByParticipant?[self.otherUser.uid]?.dateValue() ?? Date.distantPast)")
                }
            case .failure(let error):
                self.errorMessage = (self.errorMessage ?? "") + "\nSohbet bilgileri güncellenemedi: \(error.localizedDescription)"
            }
        }
    }

    func sendMessage() {
        let textToSend = newMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !textToSend.isEmpty else { return }
        self.newMessageText = "" // Alanı hemen temizle

        Task {
            do {
                try await chatService.sendMessage(
                    chatId: chatId,
                    sender: currentUser,
                    receiver: otherUser,
                    text: textToSend
                )
            } catch {
                self.errorMessage = "Mesaj gönderilemedi: \(error.localizedDescription)"
            }
        }
    }
    
    private func updateCurrentUserLastReadTimestamp() {
        print("ChatMessageViewModel: Kullanıcı (\(currentUser.uid)) için son okuma zamanı güncelleniyor (chatId: \(chatId))...")
        Task {
            do {
                try await chatService.updateUserLastReadTimestamp(chatId: chatId, forUserId: currentUser.uid)
                print("ChatMessageViewModel: Kullanıcının son okuma zamanı başarıyla güncellendi.")
            } catch {
                print("HATA (ViewModel - LastReadTimestamp Güncelleme): \(error.localizedDescription)")
            }
        }
    }

    /// Gönderilen bir mesajın diğer kullanıcı tarafından okunup okunmadığını kontrol eder.
    func isMessageReadByOtherUser(_ message: Message) -> Bool {
        guard message.senderId == currentUser.uid, // Mesajı ben göndermiş olmalıyım
              let chat = chatSession, // Chat session bilgisi olmalı
              let otherUserReadTimestamp = chat.lastReadTimestampByParticipant?[otherUser.uid] else {
            return false // Gerekli bilgi yoksa okunmamış say
        }
        // Mesajın zaman damgası, diğer kullanıcının son okuma zamanından küçük veya eşitse okunmuştur.
        return message.timestamp.dateValue() <= otherUserReadTimestamp.dateValue()
    }
}
