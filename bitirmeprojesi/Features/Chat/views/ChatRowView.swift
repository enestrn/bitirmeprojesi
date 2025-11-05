//
//  ChatRowView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 8.06.2025.
//

import SwiftUI
import FirebaseFirestore // Timestamp için

struct ChatRowView: View {
    let chat: Chat
    let counterpartyName: String
    let counterpartyProfileImageUrl: String? // Bu ViewModel'den gelecek
    let unreadCount: Int

    private var lastMessageTime: String {
        if let timestamp = chat.lastMessageTimestamp {
            let date = timestamp.dateValue()
            let formatter = DateFormatter()
            if Calendar.current.isDateInToday(date) {
                formatter.dateFormat = "HH:mm" // Bugün ise sadece saat
            } else if Calendar.current.isDateInYesterday(date) {
                return "Dün" // Dün ise "Dün"
            } else if Calendar.current.isDate(date, equalTo: Date(), toGranularity: .weekOfYear) {
                formatter.dateFormat = "EEEE" // Bu hafta içinde ise gün adı
                formatter.locale = Locale(identifier: "tr_TR") // Türkçe günler için
            } else {
                formatter.dateFormat = "dd.MM.yy" // Daha eski ise GG.AA.YY
            }
            return formatter.string(from: date)
        }
        return ""
    }
    
    var body: some View {
            HStack(spacing: 12) {
                // Karşı Taraf Profil Resmi
                Group { // AsyncImage ve placeholder'ı gruplamak için
                    if let imageUrlString = counterpartyProfileImageUrl, let url = URL(string: imageUrlString) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .frame(width: 50, height: 50)
                                    .background(Color.gray.opacity(0.1))
                                    .clipShape(Circle())
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill) // .scaledToFill yerine
                                    .frame(width: 50, height: 50)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.gray.opacity(0.1), lineWidth: 0.5))
                            case .failure:
                                defaultProfileImageView // Hata durumunda placeholder
                            @unknown default:
                                EmptyView()
                            }
                        }
                    } else {
                        defaultProfileImageView // URL yoksa placeholder
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                                Text(counterpartyName)
                                    .font(.headline)
                                    .fontWeight(unreadCount > 0 ? .bold : .semibold)
                                    .foregroundColor(unreadCount > 0 ? .primary : .secondary) // Okunmamışsa daha canlı renk
                                    .lineLimit(1)
                                
                                if let lastMessage = chat.lastMessageText, !lastMessage.isEmpty {
                                    Text(lastMessage)
                                        .font(unreadCount > 0 ? .subheadline.weight(.bold) : .subheadline) // Okunmamışsa son mesaj da kalın
                                        .foregroundColor(unreadCount > 0 ? Color(.label) : Color(.secondaryLabel)) // Okunmamışsa daha canlı
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                } else if chat.lastMessageTimestamp != nil { // Mesaj var ama metin boşsa (örn: resim gönderildi - ileride)
                                    Text("Bir medya gönderildi")
                                        .font(.subheadline).italic().foregroundColor(.gray)
                                } else {
                                    Text("Sohbeti başlatın...")
                                        .font(.subheadline).italic().foregroundColor(.gray)
                                }
                            }
                
            
            Spacer() // Zamanı ve okunmamış sayısını sağa yaslamak için
            
                VStack(alignment: .trailing, spacing: 5) {
                               Text(lastMessageTime)
                                   .font(unreadCount > 0 ? .caption.weight(.bold) : .caption)
                                   .foregroundColor(unreadCount > 0 ? .accentColor : .gray) // Okunmamışsa accent color
                               
                               if unreadCount > 0 {
                                   Text("\(unreadCount)")
                                       .font(.system(size: 10, weight: .bold)) // Biraz küçülttüm
                                       .foregroundColor(.white)
                                       .padding(5) // Biraz daha küçük padding
                                       .background(Color.red)
                                       .clipShape(Circle())
                                       .transition(.scale.combined(with: .opacity)) // Animasyon eklendi
                               } else {
                                   // Okunmamış mesaj yoksa, okunmuş ikonu (çok sessiz) veya boşluk
                                   // Sadece boşluk bırakmak daha temiz olabilir.
                                   Circle().fill(Color.clear).frame(width: 15, height: 15) // Sayaçla aynı boyutta boşluk
                               }
                           }
                           .animation(.default, value: unreadCount) // unreadCount değiştiğinde animasyon
                       }
                       .padding(.vertical, 10) // Satırın üstüne ve altına padding
                   }
    
    private var defaultProfileImageView: some View {
            Image(systemName: "person.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 50, height: 50)
                .foregroundColor(.gray.opacity(0.5)) // Biraz daha belirgin placeholder
                .clipShape(Circle())
        }
    }


// MARK: - Preview
struct ChatRowView_Previews: PreviewProvider {
    static var previews: some View {
        // Preview için güncel User ve Chat modellerini kullanalım
        let currentUserPreview = User(uid: "user1_preview", email: "me@e.com", fullName: "Ben (Preview)", userType: .customer, profileImageUrl: "https://via.placeholder.com/100/0000FF/FFFFFF?Text=Me")
        let otherUserPreview = User(uid: "user2_test", email: "other@e.com", fullName: "Ayşe Usta (Test)", userType: .plumber, profileImageUrl: "https://via.placeholder.com/100/FF0000/FFFFFF?Text=Usta")
        
        let chatWithUnread = Chat(
            id: ChatService.shared.generateChatId(forUser1: currentUserPreview.uid, user2: otherUserPreview.uid),
            participantIds: [currentUserPreview.uid, otherUserPreview.uid].sorted(),
            participantNames: [currentUserPreview.uid: currentUserPreview.fullName, otherUserPreview.uid: otherUserPreview.fullName],
            participantProfileImageUrls: [currentUserPreview.uid: currentUserPreview.profileImageUrl, otherUserPreview.uid: otherUserPreview.profileImageUrl],
            lastMessageText: "Yeni mesajım var, acil bakabilir misin?",
            lastMessageSenderId: otherUserPreview.uid, // Mesajı karşı taraf gönderdi
            lastMessageTimestamp: Timestamp(date: Date().addingTimeInterval(-60)),
            unreadMessageCount: [currentUserPreview.uid: 3] // Mevcut kullanıcı (Ben) için 3 okunmamış
        )
        
        let chatRead = Chat(
            id: ChatService.shared.generateChatId(forUser1: currentUserPreview.uid, user2: otherUserPreview.uid), // Aynı chat ID
            participantIds: [currentUserPreview.uid, otherUserPreview.uid].sorted(),
            participantNames: [currentUserPreview.uid: currentUserPreview.fullName, otherUserPreview.uid: otherUserPreview.fullName],
            participantProfileImageUrls: [currentUserPreview.uid: currentUserPreview.profileImageUrl, otherUserPreview.uid: otherUserPreview.profileImageUrl],
            lastMessageText: "Tamamdır, anladım.",
            lastMessageSenderId: currentUserPreview.uid, // Mesajı ben gönderdim
            lastMessageTimestamp: Timestamp(date: Date().addingTimeInterval(-3600 * 2)),
            unreadMessageCount: [currentUserPreview.uid: 0] // Okunmamış yok
        )

        return List {
            ChatRowView(chat: chatWithUnread,
                        counterpartyName: otherUserPreview.fullName, // ViewModel'den gelen bilgi
                        counterpartyProfileImageUrl: otherUserPreview.profileImageUrl, // ViewModel'den gelen bilgi
                        unreadCount: 3) // ViewModel'den gelen bilgi
            Divider()
            ChatRowView(chat: chatRead,
                        counterpartyName: otherUserPreview.fullName,
                        counterpartyProfileImageUrl: otherUserPreview.profileImageUrl,
                        unreadCount: 0)
        }
        .environmentObject(SessionManager()) // Eğer ChatRowView SessionManager'a ihtiyaç duyarsa (şu an duymuyor)
        .listStyle(PlainListStyle())
    }
}
