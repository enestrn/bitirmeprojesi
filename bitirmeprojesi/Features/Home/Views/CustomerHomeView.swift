// Features/Home/Views/CustomerHomeView.swift
import SwiftUI

struct CustomerHomeView: View {
    @StateObject private var viewModel = CustomerHomeViewModel()
    @EnvironmentObject var sessionManager: SessionManager

    var body: some View {
        NavigationView {
            ZStack(alignment: .topLeading) {
                // Arka plan görseli sabit ve sola hizalı
                Image("BackgroundPattern")
                    .resizable()
                    .scaledToFill()
                    .frame(width: UIScreen.main.bounds.width)
                    .opacity(0.13)
                    .ignoresSafeArea()
                    .allowsHitTesting(false) // dokunmayı engeller

                ScrollView {
                    VStack(alignment: .leading, spacing: 30) { // Ana spacing artırıldı
                        // ÖNE ÇIKAN USTALAR
                        popularPlumbersSection
                        
                        // KATEGORİ SEÇİMİ
                        categorySelectionSection
                        
                        Spacer() // İçeriği yukarı iter
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("Tesisatçım")
            .onAppear {
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - ÖNE ÇIKAN USTALAR
    private var popularPlumbersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Öne Çıkan Ustalar")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.horizontal)

            Divider().padding(.horizontal)

            if viewModel.isLoadingPopular {
                HStack {
                    Spacer()
                    ProgressView().frame(height: 210)
                    Spacer()
                }
            } else if let errorMsg = viewModel.errorMessagePopular {
                Text(errorMsg)
                    .foregroundColor(.red)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .center)
            } else if viewModel.popularPlumbers.isEmpty {
                Text("Öne çıkan usta bulunamadı.")
                    .font(.callout)
                    .foregroundColor(.gray)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .frame(height: 150)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(viewModel.popularPlumbers.prefix(6)) { plumber in
                            NavigationLink(destination: PlumberDetailView(plumber: plumber).environmentObject(sessionManager)) {
                                PopularPlumberCardView(plumber: plumber)
                                    .frame(width: 200, height: 180)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    .shadow(radius: 2)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .frame(height: 220)
            }

            Divider().padding(.horizontal)
        }
    }

    // MARK: - KATEGORİ SEÇİMİ
    private var categorySelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Kategoriler")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.horizontal)

            Divider().padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Expertise.allCases) { expertise in
                        NavigationLink(destination: CitySelectionView(selectedExpertise: expertise)) {
                            CategoryButtonView(expertise: expertise)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 5)
            }
            .frame(height: 125)
        }
    }
}

// MARK: - Preview
struct CustomerHomeView_Previews: PreviewProvider {
    static var previews: some View {
        let mockSessionManager = SessionManager()
        let currentUser = User(uid: "user1_preview", email: "u1@e.com", fullName: "Ben (Preview)", userType: .customer)
        mockSessionManager.currentUser = currentUser
        mockSessionManager.isLoadingAuthState = false

        return CustomerHomeView()
            .environmentObject(mockSessionManager)
    }
}
