import SwiftUI

struct PlumberDetailView: View {
    @StateObject private var viewModel: PlumberDetailViewModel
    @EnvironmentObject var sessionManager: SessionManager
    
    @State private var showingCreateAppointmentSheet = false
    @State private var showingChatView = false
    @State private var createdChatId: String? = nil

    init(plumber: User) {
        _viewModel = StateObject(wrappedValue: PlumberDetailViewModel(plumber: plumber))
    }

    var body: some View {
        ZStack {
            Image("BackgroundPattern")
                .resizable()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading) // 👈 sola yasla
                .clipped()
                .opacity(0.13)
                .ignoresSafeArea()


            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    headerSection

                    if sessionManager.currentUser?.userType == .customer {
                        actionButtonsForCustomer
                            .padding(.bottom, 10)
                    }

                    detailsSection
                    reviewsSection
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }

        .navigationTitle(viewModel.plumber.fullName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingCreateAppointmentSheet) {
            if let currentCustomer = sessionManager.currentUser {
                 CreateAppointmentView(plumber: viewModel.plumber, customer: currentCustomer)
                     .environmentObject(sessionManager)
            } else {
                VStack(spacing: 15) {
                    Image(systemName: "exclamationmark.lock.fill").font(.largeTitle).foregroundColor(.orange)
                    Text("Randevu talep edebilmek için lütfen giriş yapın.")
                }.padding()
            }
        }
        .background(
            NavigationLink(
                destination: Group { // Koşullu View'lar için Group
                    if let chatId = createdChatId, let currentUser = sessionManager.currentUser {
                        ChatMessageView(chatId: chatId, currentUser: currentUser, otherUser: viewModel.plumber)
                    } else {
                        // Kullanıcıya sohbetin yüklenemediğine dair bir mesaj göster
                        Text("Sohbet yüklenemedi. Lütfen tekrar deneyin veya internet bağlantınızı kontrol edin.")
                            .padding()
                            .multilineTextAlignment(.center)
                            .navigationTitle("Hata") // Opsiyonel: Hata durumu için başlık
                    }
                },
                isActive: $showingChatView
            ) { EmptyView() } // Görünür bir etiket olmasına gerek yok, programatik olarak tetikleniyor
        )
        .onAppear {
            
        }
    }

    // MARK: - Alt Görünümler

    private var headerSection: some View {
        VStack(alignment: .center, spacing: 12) {
            // --- PROFİL RESMİ GÜNCELLEMESİ ---
                       Group { // AsyncImage ve placeholder'ı gruplamak için
                           if let imageUrlString = viewModel.plumber.profileImageUrl, let url = URL(string: imageUrlString) {
                               AsyncImage(url: url) { phase in
                                   switch phase {
                                   case .empty:
                                       ProgressView()
                                           .frame(width: 100, height: 100)
                                           .background(Color.gray.opacity(0.1))
                                           .clipShape(Circle())
                                   case .success(let image):
                                       image
                                           .resizable()
                                           .aspectRatio(contentMode: .fill)
                                           .frame(width: 100, height: 100)
                                           .clipShape(Circle())
                                           .overlay(Circle().stroke(Color.gray.opacity(0.2), lineWidth: 1))
                                   case .failure:
                                       Image(systemName: "person.crop.circle.fill") // Hata durumunda placeholder
                                           .resizable().scaledToFit().frame(width: 100, height: 100)
                                           .foregroundColor(.gray.opacity(0.5))
                                   @unknown default:
                                       EmptyView()
                                   }
                               }
                           } else {
                               // URL yoksa placeholder göster
                               Image(systemName: "person.crop.circle.fill")
                                   .resizable()
                                   .scaledToFit()
                                   .frame(width: 100, height: 100)
                                   .foregroundColor(.gray.opacity(0.5))
                           }
                       }
                       .padding(.top)
                       // --- PROFİL RESMİ GÜNCELLEMESİ SONU ---

            Text(viewModel.plumber.fullName).font(.title).fontWeight(.bold).multilineTextAlignment(.center)

            HStack(spacing: 5) {
                Image(systemName: "star.fill").foregroundColor(.yellow)
                Text(String(format: "%.1f", viewModel.plumber.averageRating ?? 0.0)).fontWeight(.semibold)
                if let ratingCount = viewModel.plumber.ratingCount, ratingCount > 0 {
                    Text("(\(ratingCount) değerlendirme)").font(.caption).foregroundColor(.gray)
                } else {
                    Text("(Henüz Değerlendirme Yok)").font(.caption).foregroundColor(.gray)
                }
            }
            
            if viewModel.plumber.isApproved ?? false {
                if viewModel.plumber.isAvailable ?? true {
                    Label("Müsait", systemImage: "checkmark.circle.fill").font(.footnote).foregroundColor(.green)
                } else {
                    Label("Meşgul", systemImage: "clock.fill").font(.footnote).foregroundColor(.orange)
                }
            } else {
                Label("Onay Bekliyor", systemImage: "hourglass").font(.footnote).foregroundColor(.gray)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let bio = viewModel.plumber.bio, !bio.isEmpty {
                DetailRow(title: "Hakkında", content: bio)
            }

            if !viewModel.plumber.expertiseEnumArray.isEmpty {
                DetailRow(title: "Uzmanlık Alanları", content: viewModel.plumber.expertiseEnumArray.map { $0.displayName }.joined(separator: " • "))
            }

            if !viewModel.plumber.serviceRegionsEnumArray.isEmpty {
                DetailRow(title: "Hizmet Bölgeleri", content: viewModel.plumber.serviceRegionsEnumArray.map { $0.displayName }.joined(separator: " • "))
            }
            
            // Çalışma saatleri için bir alan (User modeline eklenmişti)
            if let workingHours = viewModel.plumber.workingHours, !workingHours.isEmpty { // User modelinde workingHours olmalı
                DetailRow(title: "Çalışma Saatleri", content: workingHours)
            }
            
            if let certUrlString = viewModel.plumber.certificateUrl, !certUrlString.isEmpty, let url = URL(string: certUrlString) {
                Link(destination: url) {
                    HStack {
                        Image(systemName: "doc.text.magnifyingglass")
                        Text("Yetki Belgesini Görüntüle")
                        Spacer()
                        Image(systemName: "arrow.up.forward.app")
                    }
                    .foregroundColor(.accentColor) // Temanın accent rengini kullanır
                    .padding(.vertical, 5)
                }
                Divider() // Link altına ayırıcı
            }
        }
    }
    
    @ViewBuilder
    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Değerlendirmeler")
                    .font(.title3).fontWeight(.bold)
                Spacer()
                if viewModel.reviews.count > 3 {
                    NavigationLink(
                        destination: AllReviewsView( // Ayrı bir View olmalı
                            plumberName: viewModel.plumber.fullName,
                            reviews: viewModel.reviews // Tüm yorumları gönder
                        )
                    ) {
                        Text("Tümü (\(viewModel.reviews.count))")
                            .font(.callout)
                            .foregroundColor(.accentColor)
                    }
                }
            }
            .padding(.bottom, 5)

            if viewModel.isLoadingReviews {
                HStack { Spacer(); ProgressView("Yorumlar yükleniyor..."); Spacer() }.padding(.vertical)
            } else if let errorMsg = viewModel.reviewsErrorMessage {
                Text(errorMsg).foregroundColor(.red).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            } else if viewModel.reviews.isEmpty {
                Text("Bu tesisatçı için henüz değerlendirme yapılmamış.")
                    .font(.subheadline).foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .center).padding(.vertical)
            } else {
                ForEach(viewModel.reviews.prefix(3)) { review in // Sadece ilk 3 yorumu göster
                    ReviewRowView(review: review) // ReviewRowView ayrı bir dosyada olmalı
                    if review.id != viewModel.reviews.prefix(3).last?.id { // Son eleman değilse ayırıcı ekle
                        Divider().padding(.leading, 40) // Profil resmi hizasından
                    }
                }
            }
        }
        .padding(.top) // Üstteki section'dan ayırmak için
    }

    @ViewBuilder
    private var actionButtonsForCustomer: some View {
        if let currentUser = sessionManager.currentUser,
           currentUser.userType == .customer,
           (viewModel.plumber.isApproved ?? false) { // Tesisatçı onaylı olmalı
            
            VStack(spacing: 12) {
                Button(action: {
                    Task {
                        do {
                            self.createdChatId = try await ChatService.shared.getOrCreateChat(
                                withUser1: currentUser,
                                user2: viewModel.plumber
                            )
                            self.showingChatView = true // NavigationLink'i tetikle
                        } catch {
                            print("HATA (PlumberDetailView - Mesaj): Sohbet başlatılamadı - \(error.localizedDescription)")
                            
                        }
                    }
                }) {
                    Label("Tesisatçıya Mesaj Gönder", systemImage: "paperplane.fill")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }

                Button(action: {
                    showingCreateAppointmentSheet = true
                }) {
                    Text("Randevu Talep Et")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue) // AppTheme.primaryColor
                        .foregroundColor(.white)
                        .cornerRadius(10) // AppTheme.cornerRadius
                }
            }
            .padding(.top, 5) // Buton grubunun üstüne biraz boşluk
        } else if sessionManager.currentUser?.userType == .customer && !(viewModel.plumber.isApproved ?? false) {
            Text("Bu tesisatçı şu anda aktif olarak hizmet verememektedir.")
                .font(.callout)
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding()
        }
    }
}

struct DetailRow: View {
    let title: String
    let content: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
            Text(content)
                .font(.body)
        }
        Divider()
            .padding(.top, 8)
    }
}



// MARK: - Preview
struct PlumberDetailView_Previews: PreviewProvider {
    static var previews: some View {
        let mockPlumber = User(
            uid: "detailPlum1", email: "detail@mail.com", fullName: "Detaylı Usta Mehmet Yılmaz",
            userType: .plumber, phoneNumber: "5559876543",
            companyName: "Yılmaz Tesisat Çözümleri",
            expertise: ["water", "gas", "electricity"],
            serviceRegions: [ServiceRegion.istanbulAsia.rawValue, ServiceRegion.ankara.rawValue],
            bio: "20 yıllık tecrübemle her türlü su, doğalgaz ve elektrik tesisatı işlerinizde yanınızdayım.",
            certificateUrl: "https://www.example.com/sertifika.pdf",
            averageRating: 4.9, ratingCount: 152,
            isApproved: true, isAvailable: true,
            workingHours: "Hafta içi 09:00 - 18:00" // Örnek çalışma saati eklendi
        )
        
        let mockSessionManager = SessionManager()
        let mockCustomer = User(uid: "custPrev1", email: "prev@cust.com", fullName: "Preview Müşteri", userType: .customer)
        mockSessionManager.currentUser = mockCustomer
        mockSessionManager.isLoadingAuthState = false
        
        

        return NavigationView {
            PlumberDetailView(plumber: mockPlumber)
                .environmentObject(mockSessionManager)
        }
    }
}
