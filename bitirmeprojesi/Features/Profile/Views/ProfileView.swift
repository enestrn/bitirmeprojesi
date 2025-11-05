// ProfileView.swift
import SwiftUI
import FirebaseFirestore // Review ve Timestamp için

struct ProfileView: View {
    @EnvironmentObject var sessionManager: SessionManager
    @State private var showingEditProfileSheet = false
    
    // Tesisatçıya ait yorumları tutmak için @State
    @State private var plumberReviews: [Review] = []
    @State private var isLoadingReviews: Bool = false
    @State private var reviewsErrorMessage: String? = nil
    // Firestore listener'ını tutmak için (opsiyonel, eğer sürekli dinleme yapacaksanız)
    @State private var reviewsListenerRegistration: ListenerRegistration? = nil

    var body: some View {
        NavigationView {
            ZStack {
                Image("BackgroundPattern")
                    .resizable()
                    .scaledToFill()
                    .frame(width: UIScreen.main.bounds.width)
                    .opacity(0.13) // Opaklığı biraz düşürdüm, öncekiyle aynı yapabilirsiniz
                    .ignoresSafeArea()
                
                if let user = sessionManager.currentUser {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) { // Kartlar arası boşluk artırıldı
                            
                            ProfileHeaderCard(user: user)
                                .padding(.top) // Üstten biraz boşluk

                            ProfileInfoCard(title: "Kişisel Bilgiler", iconName: "person.text.rectangle.fill") {
                                InfoRow(label: "E-posta", value: user.email)
                                if let phone = user.phoneNumber, !phone.isEmpty {
                                    InfoRow(label: "Telefon", value: phone)
                                }
                            }
                            
                            ProfileInfoCard(title: "Hesap Bilgileri", iconName: "key.fill") {
                                InfoRow(label: "Hesap Türü", value: user.userType.displayName)
                                
                                if user.userType == .plumber {
                                    if let companyName = user.companyName, !companyName.isEmpty {
                                        InfoRow(label: "Firma Adı", value: companyName)
                                    }
                                    if !user.expertiseEnumArray.isEmpty {
                                        InfoRow(label: "Uzmanlıklar", value: user.expertiseEnumArray.map { $0.displayName }.joined(separator: ", "))
                                    }
                                    if !user.serviceRegionsEnumArray.isEmpty {
                                        InfoRow(label: "Hizmet Bölgeleri", value: user.serviceRegionsEnumArray.map { $0.displayName }.joined(separator: ", "))
                                    }
                                    if let workingHours = user.workingHours, !workingHours.isEmpty {
                                        InfoRow(label: "Çalışma Saatleri", value: workingHours)
                                    }
                                    if let bio = user.bio, !bio.isEmpty {
                                        InfoRow(label: "Hakkında", value: bio, isMultiline: true)
                                    }
                                }
                            }
                            
                            if user.userType == .plumber {
                                reviewsNavigationCard(for: user) // Ayrı bir ViewBuilder property
                            }
                            
                            logoutButtonSection
                                .padding(.bottom) // En altta boşluk
                        }
                        .padding(.horizontal) // ScrollView içeriğine genel yatay padding
                        .padding(.bottom, 20) // ScrollView en altına ekstra boşluk
                    }
                    .navigationTitle("Profilim")
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Profil Düzenle") {
                                showingEditProfileSheet = true
                            }
                        }
                    }
                    .sheet(isPresented: $showingEditProfileSheet) {
                        if let userToEdit = sessionManager.currentUser {
                            NavigationView {
                                ProfileEditView(currentUser: userToEdit, sessionManager: sessionManager)
                            }
                        }
                    }
                    .onAppear {
                        // Eğer kullanıcı tesisatçı ise ve yorumlar henüz çekilmemişse veya listener yoksa
                        if user.userType == .plumber && reviewsListenerRegistration == nil {
                            fetchAndListenForReviews(plumberId: user.uid)
                        }
                    }
                    .onDisappear {
                        // View kaybolduğunda Firestore listener'ını kaldır
                        reviewsListenerRegistration?.remove()
                        reviewsListenerRegistration = nil
                        print("ProfileView: Yorumlar için listener kaldırıldı.")
                    }
                } else {
                    VStack { // Kullanıcı yüklenemedi veya yok durumu
                        Spacer()
                        ProgressView("Kullanıcı bilgileri yükleniyor...")
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    // Çıkış Yap Butonu için ayrı bir ViewBuilder property
    private var logoutButtonSection: some View {
        Button(action: {
            sessionManager.signOut()
        }) {
            HStack(spacing: 8) { // İkon ve yazı arasına biraz boşluk
                Spacer()
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    // .font(.headline) // İkon boyutunu yazıya uydurmak için (opsiyonel)
                Text("Çıkış Yap")
                    // .font(.headline) // Yazı boyutunu büyütmek için
                    .font(.system(size: 17, weight: .semibold)) // Özel boyut ve kalınlık
                    // .fontWeight(.semibold) // VEYA .fontWeight(.bold)
                Spacer()
            }
            .padding() // Butonun iç padding'i
            .frame(maxWidth: .infinity) // Butonun yatayda tüm alanı kaplamasını sağlar
            .foregroundColor(.white)    // Yazı ve ikon rengi beyaz
            .background(Color.red)      // Butonun arka planı kırmızı
            .cornerRadius(12)           // Köşeleri yuvarlat
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    @ViewBuilder
    private func reviewsNavigationCard(for plumber: User) -> some View {
        ProfileInfoCard(title: "Değerlendirmelerim", iconName: "star.bubble.fill") {
        
            
            if isLoadingReviews && plumberReviews.isEmpty { // İlk yükleme için
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .padding(.vertical, 5)
            } else if let errorMsg = reviewsErrorMessage {
                Text(errorMsg)
                    .font(.caption)
                    .foregroundColor(.red)
            } else {
                NavigationLink(destination: AllReviewsView(plumberName: plumber.fullName, reviews: plumberReviews)) {
                    HStack {
                        Text("Aldığım Yorumları Gör (\(plumberReviews.count))") // Yorum sayısını göster
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .foregroundColor(.accentColor)
                }
            }
        }
    }

    private func fetchAndListenForReviews(plumberId: String) {
        print("ProfileView: Tesisatçı (\(plumberId)) için yorumlar dinleniyor...")
        isLoadingReviews = true
        reviewsErrorMessage = nil
        
        // Önceki listener'ı kaldır (eğer varsa)
        reviewsListenerRegistration?.remove()

        let db = Firestore.firestore()
        let query = db.collection("reviews")
                      .whereField("plumberId", isEqualTo: plumberId)
                      .order(by: "createdAt", descending: true)

        reviewsListenerRegistration = query.addSnapshotListener { querySnapshot, error in
            isLoadingReviews = false // Her durumda yükleme bitti
            if let error = error {
                self.reviewsErrorMessage = "Yorumlar yüklenemedi: \(error.localizedDescription)"
                print("ProfileView HATA: Yorumlar çekilemedi - \(error.localizedDescription)")
                self.plumberReviews = [] // Hata durumunda listeyi boşalt
                return
            }
            
            guard let documents = querySnapshot?.documents else {
                print("ProfileView: Yorum dokümanları bulunamadı.")
                self.plumberReviews = [] // Doküman yoksa boş dizi
                return
            }
            
            self.plumberReviews = documents.compactMap { document -> Review? in
                try? document.data(as: Review.self)
            }
            print("ProfileView: \(self.plumberReviews.count) adet yorum başarıyla çekildi/güncellendi.")
            self.reviewsErrorMessage = nil // Başarılı olunca hata mesajını temizle
        }
    }
}



struct ProfileHeaderCard: View {
    let user: User
    
    var body: some View {
        HStack(spacing: 16) {
            Group {
                if let imageUrlString = user.profileImageUrl, let url = URL(string: imageUrlString) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ProgressView().frame(width: 80, height: 80)
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: .fill)
                        case .failure:
                            Image(systemName: "person.circle.fill").resizable().scaledToFit().foregroundColor(.gray)
                        @unknown default:
                            EmptyView()
                        }
                    }
                } else {
                    Image(systemName: "person.circle.fill").resizable().scaledToFit().foregroundColor(.gray)
                }
            }
            .frame(width: 80, height: 80)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.gray.opacity(0.3), lineWidth: 1))
            
            Text(user.fullName)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(Color(UIColor.label))
            
            Spacer()
        }
        .padding()
        .background(Color.white) // Arka planı diğer kartlarla aynı yaptım
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct ProfileInfoCard<Content: View>: View {
    let title: String
    let iconName: String?
    @ViewBuilder let content: Content
    
    init(title: String, iconName: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.iconName = iconName
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if let iconName = iconName {
                    Image(systemName: iconName)
                        .font(.headline)
                        .foregroundColor(.accentColor)
                }
                Text(title)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(Color(UIColor.label))
            }
            .padding(.bottom, 4)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 10) {
                content
            }
        }
        .padding()
        .background(Color.white) // Arka planı standart hale getirdim
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var isMultiline: Bool = false

    var body: some View {
        HStack(alignment: isMultiline ? .top : .firstTextBaseline) {
            Text("\(label):")
                .font(.callout)
                .foregroundColor(Color(UIColor.secondaryLabel))
                .frame(width: 130, alignment: .leading)

            if isMultiline {
                Text(value)
                    .font(.callout)
                    .foregroundColor(Color(UIColor.label))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(value)
                    .font(.callout)
                    .foregroundColor(Color(UIColor.label))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}




