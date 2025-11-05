import SwiftUI

struct ChatListView: View {
    @EnvironmentObject var sessionManager: SessionManager
    @StateObject private var viewModel: ChatListViewModel

    init(sessionManager: SessionManager) {
        _viewModel = StateObject(wrappedValue: ChatListViewModel(sessionManager: sessionManager))
    }

    var body: some View {
        NavigationView {
            ZStack { // <-- 1. Ana ZStack eklendi
                Image("BackgroundPattern") // <-- 2. Arka plan görseli
                    .resizable()
                    .scaledToFill()
                    .frame(width: UIScreen.main.bounds.width)
                    .opacity(0.13) // İstediğiniz opaklık değeri
                    .ignoresSafeArea()

                contentBasedOnState
            } // ZStack sonu
            .navigationTitle("Mesajlar")
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Content Based on State (ViewBuilder)
    @ViewBuilder
    private var contentBasedOnState: some View {
        if viewModel.isLoading {
            VStack {
                Spacer()
                ProgressView("Sohbetler Yükleniyor...")
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // .background(.clear) // Zaten ZStack sayesinde şeffaf olacak
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 15) {
                Spacer()
                Image(systemName: "exclamationmark.bubble.fill")
                    .font(.system(size: 50)).foregroundColor(.red).padding(.bottom, 5)
                Text(errorMessage)
                    .foregroundColor(.red).multilineTextAlignment(.center).padding(.horizontal)
                Button("Tekrar Dene") {
                    if let userId = sessionManager.currentUser?.uid {
                        viewModel.listenForUserChats(userId: userId)
                    }
                }
                .padding(.top).buttonStyle(.borderedProminent).tint(.blue)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).padding()
            // .background(.clear)
        } else if viewModel.chats.isEmpty {
            VStack(spacing: 15) {
                Spacer()
                Image(systemName: "message.badge.fill")
                    .font(.system(size: 60)).foregroundColor(.gray.opacity(0.7)).padding(.bottom, 5)
                Text("Henüz hiç sohbetiniz bulunmuyor.")
                    .font(.title3).foregroundColor(.gray).padding(.horizontal)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            // Sohbetler varsa List ile göster
            List {
                ForEach(viewModel.chats) { chat in
                    if let currentUser = sessionManager.currentUser,
                       let otherUserDetails = viewModel.getCounterpartyDetails(for: chat),
                       let otherUserObject = viewModel.getOtherUserObject(for: chat),
                       let chatId = chat.id {
                        
                        NavigationLink(
                            destination: ChatMessageView(
                                chatId: chatId,
                                currentUser: currentUser,
                                otherUser: otherUserObject
                            )
                        ) {
                            ChatRowView(
                                chat: chat,
                                counterpartyName: otherUserDetails.name,
                                counterpartyProfileImageUrl: otherUserDetails.profileImageUrl,
                                unreadCount: viewModel.unreadMessageCount(for: chat)
                            )
                        }
                        .listRowBackground(Color.clear) // <-- 4. Her satırın arka planını şeffaf yap
                        // .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 16)) // Gerekirse sağdaki ok için boşluk ayarı
                    } else {
                        HStack {
                            Image(systemName: "questionmark.circle").foregroundColor(.orange)
                            Text("Sohbet bilgisi yüklenemedi.")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .listRowBackground(Color.clear) // Hata satırı için de
                    }
                }
            }
            .listStyle(PlainListStyle())
            .scrollContentBackground(.hidden) // <-- 3. List'in kendi arka planını gizle
            .refreshable {
                if let userId = sessionManager.currentUser?.uid {
                    print("Chat listesi yenileniyor (refreshable)...")
                    viewModel.listenForUserChats(userId: userId)
                }
            }
        }
    }
}

// MARK: - Preview
struct ChatListView_Previews: PreviewProvider {
    static var previews: some View {
        let mockSessionManager = SessionManager()
        let currentUser = User(uid: "user1_preview", email: "u1@e.com", fullName: "Ben (Preview)", userType: .customer)
        mockSessionManager.currentUser = currentUser
        mockSessionManager.isLoadingAuthState = false

        return ChatListView(sessionManager: mockSessionManager)
    }
}

