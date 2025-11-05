// Features/Chat/Views/ChatMessageView.swift
import SwiftUI

struct ChatMessageView: View {
    @StateObject var viewModel: ChatMessageViewModel
    // @Environment(\.presentationMode) var presentationMode // Genellikle NavView'da geri butonu olur

    init(chatId: String, currentUser: User, otherUser: User) {
        _viewModel = StateObject(wrappedValue: ChatMessageViewModel(chatId: chatId,
                                                                  currentUser: currentUser,
                                                                  otherUser: otherUser))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scrollViewProxy in
                ScrollView {
                    if viewModel.isLoadingMessages && viewModel.messages.isEmpty {
                        ProgressView("Mesajlar yükleniyor...").padding(.top, 50)
                    }
                    LazyVStack(spacing: 10) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(
                                message: message,
                                isCurrentUser: message.senderId == viewModel.currentUser.uid,
                                isReadByOther: viewModel.isMessageReadByOtherUser(message)
                            )
                            .id(message.id)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top)
                    .onChange(of: viewModel.messages.count) { _ in scrollToBottom(scrollViewProxy, messages: viewModel.messages) }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                             scrollToBottom(scrollViewProxy, messages: viewModel.messages, animated: false)
                        }
                    }
                }
            }
            messageInputArea
        }
        .navigationTitle(viewModel.otherUser.fullName)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Hata", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "Bilinmeyen bir sohbet hatası oluştu.")
        }
    }
    
    private var messageInputArea: some View {
        HStack(spacing: 12) {
            TextField("Mesajınızı yazın...", text: $viewModel.newMessageText, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(EdgeInsets(top: 10, leading: 15, bottom: 10, trailing: 15))
                .background(Color(.systemGray6))
                .clipShape(Capsule())
                .lineLimit(1...5)
            
            Button(action: viewModel.sendMessage) {
                Image(systemName: "paperplane.circle.fill")
                    .font(.title)
                    .foregroundColor(viewModel.newMessageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray.opacity(0.5) : .blue)
            }
            .disabled(viewModel.newMessageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
        .background(.thinMaterial)
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, messages: [Message], animated: Bool = true) {
        guard let lastMessageId = messages.last?.id else { return }
        if animated {
            withAnimation(.spring()) { proxy.scrollTo(lastMessageId, anchor: .bottom) }
        } else {
            proxy.scrollTo(lastMessageId, anchor: .bottom)
        }
    }
}

// Mesaj Balonu View'ı
struct MessageBubble: View {
    let message: Message
    let isCurrentUser: Bool
    let isReadByOther: Bool

    var body: some View {
        HStack {
            if isCurrentUser { Spacer(minLength: UIScreen.main.bounds.width * 0.2) }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 3) {
                Text(message.text)
                    .padding(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                    .background(isCurrentUser ? Color.blue.opacity(0.9) : Color(.systemGray5))
                    .foregroundColor(isCurrentUser ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                HStack(spacing: 5) {
                    Text(message.timestamp.dateValue(), style: .time)
                        .font(.caption2)
                        .foregroundColor(.gray)
                    
                    if isCurrentUser {
                        Image(systemName: isReadByOther ? "checkmark.message.fill" : "checkmark.message")
                            .font(.caption2)
                            .foregroundColor(isReadByOther ? .blue : .gray.opacity(0.7))
                    }
                }
                // DÜZELTİLMİŞ KISIM (View Extension'ı ile)
                .if(isCurrentUser) { view in
                    view.padding(.trailing, 6)
                }
                .if(!isCurrentUser) { view in
                    view.padding(.leading, 6) // Eğer alıcı tarafında da özel bir hizalama istenirse.
                }
            }
            
            if !isCurrentUser { Spacer(minLength: UIScreen.main.bounds.width * 0.2) }
        }
        
    }
}

// MARK: - Preview
struct ChatMessageView_Previews: PreviewProvider {
    static var previews: some View {
        let currentUser = User(uid: "user1_preview", email: "u1@e.com", fullName: "Ben", userType: .customer)
        let otherUser = User(uid: "user2_preview", email: "u2@e.com", fullName: "Tesisatçı Ahmet", userType: .plumber)
        let chatId = ChatService.shared.generateChatId(forUser1: currentUser.uid, user2: otherUser.uid)
        
        return NavigationView {
            ChatMessageView(chatId: chatId, currentUser: currentUser, otherUser: otherUser)
        }
    }
}

// MARK: - Conditional Modifier Extension
extension View {
    @ViewBuilder func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}
