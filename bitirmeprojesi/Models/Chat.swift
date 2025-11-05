//
//  Chat.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

import Foundation
import FirebaseFirestore

struct Chat: Codable, Identifiable, Hashable {
    @DocumentID var id: String? // İki kullanıcının UID'lerinin birleşimi (örn: uid1_uid2)
    
    let participantIds: [String]
    var participantNames: [String: String] // Key: userId, Value: Kullanıcı Adı
    var participantProfileImageUrls: [String: String?]?

    var lastMessageText: String?
    var lastMessageSenderId: String?
    var lastMessageTimestamp: Timestamp?
    
    // YENİ: Her katılımcının bu sohbeti en son ne zaman okuduğunu tutar
    var lastReadTimestampByParticipant: [String: Timestamp]?
    
    // Key: userId, Value: okunmamış mesaj sayısı
    var unreadMessageCount: [String: Int]?

    init(id: String? = nil,
            participantIds: [String],
            participantNames: [String: String],
            participantProfileImageUrls: [String: String?]? = nil,
            lastMessageText: String? = nil,
            lastMessageSenderId: String? = nil,
            lastMessageTimestamp: Timestamp? = nil,
            lastReadTimestampByParticipant: [String: Timestamp]? = nil, // YENİ PARAMETRE
            unreadMessageCount: [String: Int]? = nil) {
            
            self.id = id
            self.participantIds = participantIds
            self.participantNames = participantNames
            self.participantProfileImageUrls = participantProfileImageUrls
            self.lastMessageText = lastMessageText
            self.lastMessageSenderId = lastMessageSenderId
            self.lastMessageTimestamp = lastMessageTimestamp
            self.lastReadTimestampByParticipant = lastReadTimestampByParticipant // YENİ ATAMA
            self.unreadMessageCount = unreadMessageCount
        }
    }
