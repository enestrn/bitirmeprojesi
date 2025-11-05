//
//  Message.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

// Models/Message.swift
import Foundation
import FirebaseFirestore

struct Message: Codable, Identifiable, Hashable { // Hashable eklendi
    @DocumentID var id: String? // Firestore'un messages alt koleksiyonu için üreteceği ID
    
    let senderId: String    // Mesajı gönderen kullanıcının UID'si
    let receiverId: String  // Mesajı alan kullanıcının UID'si (Chat odasının diğer üyesi)
    let text: String        // Mesaj içeriği
    let timestamp: Timestamp // Mesajın gönderilme zamanı
    
    var isRead: Bool = false // Alıcı tarafından okundu mu? (İleride eklenebilir)
    var isReadByReceiver: Bool = false
    var lastReadTimestampByParticipant: [String: Timestamp]?
    
  

    init(id: String? = nil,
         senderId: String,
         receiverId: String,
         text: String,
         timestamp: Timestamp = Timestamp(date: Date()),
         isRead: Bool = false) {
        
        self.id = id
        self.senderId = senderId
        self.receiverId = receiverId
        self.text = text
        self.timestamp = timestamp
        self.isRead = isRead
    }
}
