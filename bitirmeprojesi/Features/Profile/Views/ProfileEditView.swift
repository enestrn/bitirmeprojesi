// Features/Profile/Views/ProfileEditView.swift
import SwiftUI
import UniformTypeIdentifiers // .fileImporter için
import PhotosUI // .photosPicker için (iOS 16+)

struct ProfileEditView: View {
    @StateObject private var viewModel: ProfileEditViewModel
    @Environment(\.presentationMode) var presentationMode
    
    @State private var showingPhotoPicker = false // Fotoğraf seçici için
    @State private var selectedPhotoItem: PhotosPickerItem? = nil // Seçilen fotoğraf öğesi
    
    @State private var showingFileImporter = false // Sertifika seçici için

    init(currentUser: User, sessionManager: SessionManager) {
        _viewModel = StateObject(wrappedValue: ProfileEditViewModel(currentUser: currentUser,
                                                                 sessionManager: sessionManager))
    }

    var body: some View {
        NavigationView {
            Form {
                // MARK: - Profil Fotoğrafı Bölümü
                Section(header: Text("Profil Fotoğrafı")) {
                    VStack(alignment: .center, spacing: 15) {
                        // Mevcut veya yeni seçilen resmi göster
                        if let selectedImage = viewModel.selectedProfileUIImage {
                            Image(uiImage: selectedImage)
                                .resizable().scaledToFill()
                                .frame(width: 120, height: 120).clipShape(Circle())
                                .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 1))
                        } else if let imageUrlString = viewModel.currentProfileImageUrlString,
                                  let imageUrl = URL(string: imageUrlString) {
                            AsyncImage(url: imageUrl) { phase in
                                switch phase {
                                case .empty:
                                    ProgressView().frame(width: 120, height: 120)
                                case .success(let image):
                                    image.resizable().scaledToFill()
                                        .frame(width: 120, height: 120).clipShape(Circle())
                                        .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 1))
                                case .failure:
                                    placeholderImageView // Hata durumunda placeholder
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        } else {
                            placeholderImageView // Varsayılan placeholder
                        }
                        
                        HStack(spacing: 20) {
                            Button("Fotoğraf Seç/Değiştir") {
                                showingPhotoPicker = true
                            }
                            .buttonStyle(.bordered) // Buton stili
                            
                            if viewModel.currentProfileImageUrlString != nil || viewModel.selectedProfileUIImage != nil {
                                Button("Resmi Kaldır", role: .destructive) {
                                    Task {
                                        await viewModel.removeProfileImage() // ViewModel'deki fonksiyon
                                    }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        
                        if viewModel.isUploadingProfileImage {
                            ProgressView("Fotoğraf yükleniyor...")
                        }
                    }
                    .frame(maxWidth: .infinity) // VStack'i ortalamak için
                    .padding(.vertical)
                }

                // MARK: - Kişisel Bilgiler
                Section {
                    TextField("Ad Soyad", text: $viewModel.fullName)
                    TextField("Telefon Numarası", text: $viewModel.phoneNumber)
                        .keyboardType(.phonePad)
                } header: {
                    Text("Kişisel Bilgiler")
                }

                // MARK: - Tesisatçıya Özel Alanlar
                if viewModel.userType == .plumber {
                    Section {
                        TextField("Firma Adı (Opsiyonel)", text: $viewModel.companyName)
                        expertiseSelectionView
                        serviceRegionsSelectionView
                        workingHoursEditorView // Çalışma saatleri için alt görünüm
                        bioEditorView
                        certificateSectionView
                    } header: {
                        Text("Tesisatçı Bilgileri")
                    }
                }
                
                // MARK: - Hata Mesajı
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Profili Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") { presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { viewModel.saveChanges() }) {
                        if viewModel.isLoading { // Genel yükleme veya dosya yüklemeleri
                            ProgressView()
                        } else {
                            Text("Kaydet")
                        }
                    }
                    // Butonu, herhangi bir yükleme işlemi varsa pasif yap
                    .disabled(viewModel.isLoading || viewModel.isUploadingProfileImage || viewModel.isUploadingCertificate)
                }
            }
            .onReceive(viewModel.$updateSuccessful) { successful in
                if successful {
                    presentationMode.wrappedValue.dismiss()
                }
            }
            // Sertifika için .fileImporter
            .fileImporter(isPresented: $showingFileImporter, allowedContentTypes: [UTType.pdf], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first { viewModel.certificateSelected(url: url) }
                case .failure(let error):
                    viewModel.errorMessage = "Sertifika seçilemedi: \(error.localizedDescription)"
                }
            }
            // Profil resmi için .photosPicker (iOS 16+)
            .photosPicker(
                isPresented: $showingPhotoPicker,
                selection: $selectedPhotoItem, // @State PhotosPickerItem?
                matching: .images, // Sadece resimler
                photoLibrary: .shared()
            )
            // Seçilen item değiştiğinde ViewModel'i güncelle
            .onChange(of: selectedPhotoItem) { newItemFromPicker in // Parametre adını değiştirdim
                Task {
                    await viewModel.processSelectedPhotoItem(newItemFromPicker)
                }
            }
        }
    }

    // MARK: - Alt Görünümler
    public var placeholderImageView: some View {
        Image(systemName: "person.crop.circle.fill")
            .resizable().scaledToFit()
            .frame(width: 120, height: 120)
            .foregroundColor(.gray.opacity(0.4)) // Biraz daha soluk
            .overlay(Circle().stroke(Color.gray.opacity(0.2), lineWidth: 1)) // Hafif çerçeve
    }
    
    private var expertiseSelectionView: some View {
        VStack(alignment: .leading, spacing: 5) { // Spacing ayarlandı
            Text("Uzmanlık Alanları").font(.callout).foregroundColor(.secondary)
            ForEach(viewModel.allExpertiseOptions) { expertise in
                Button(action: { viewModel.toggleExpertiseSelection(expertise) }) {
                    HStack {
                        Text(expertise.displayName)
                        Spacer()
                        Image(systemName: viewModel.selectedExpertise.contains(expertise) ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(viewModel.selectedExpertise.contains(expertise) ? .accentColor : .gray)
                    }
                    .padding(.vertical, 6) // Padding ayarlandı
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.vertical, 8)
    }

    private var serviceRegionsSelectionView: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Hizmet Verdiğiniz Bölgeler").font(.callout).foregroundColor(.secondary)
            ForEach(viewModel.allServiceRegionOptions) { region in
                Button(action: { viewModel.toggleServiceRegionSelection(region) }) {
                    HStack {
                        Text(region.displayName)
                        Spacer()
                        Image(systemName: viewModel.selectedServiceRegions.contains(region) ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(viewModel.selectedServiceRegions.contains(region) ? .accentColor : .gray)
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.vertical, 8)
    }

    private var workingHoursEditorView: some View { 
        VStack(alignment: .leading) {
             Text("Çalışma Saatleri (örn: H.içi 09-18)").font(.callout).foregroundColor(.secondary)
             TextEditor(text: $viewModel.workingHours)
                 .frame(minHeight: 60, maxHeight: 100)
                 .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                 .autocorrectionDisabled() // Otomatik düzeltmeyi kapat (isteğe bağlı)
        }
        .padding(.vertical, 8)
    }

    private var bioEditorView: some View {
        VStack(alignment: .leading) {
             Text("Hakkında (Opsiyonel)").font(.callout).foregroundColor(.secondary)
             TextEditor(text: $viewModel.bio)
                 .frame(minHeight: 80, maxHeight: 150)
                 .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                 .autocorrectionDisabled()
        }
        .padding(.vertical, 8)
    }

    private var certificateSectionView: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Yetki Belgesi (PDF)").font(.headline)
            if let certUrlString = viewModel.existingCertificateUrlString, !certUrlString.isEmpty {
                HStack {
                    Image(systemName: "doc.text.fill").foregroundColor(.green)
                    Text("Mevcut Sertifika Yüklü").font(.subheadline)
                    Spacer()
                    Button { Task { await viewModel.removeExistingCertificate() } } label: {
                        Image(systemName: "trash").foregroundColor(.red)
                    }.buttonStyle(BorderlessButtonStyle())
                }
                .padding(.vertical, 5)
            }
            Button(action: { showingFileImporter = true }) {
                HStack { Image(systemName: "doc.badge.plus"); Text(viewModel.selectedCertificateFileName != nil ? "Sertifikayı Değiştir" : "Yeni Sertifika Seç") }
            }.padding(.vertical, 5)
            if let fileName = viewModel.selectedCertificateFileName {
                HStack { Image(systemName: "checkmark.seal.fill").foregroundColor(.blue); Text("Seçilen: \(fileName)").font(.caption).lineLimit(1).truncationMode(.middle) }
            }
            if viewModel.isUploadingCertificate {
                VStack(alignment: .leading) { Text("Sertifika yükleniyor...").font(.caption); ProgressView(value: viewModel.certificateUploadProgress, total: 1.0).progressViewStyle(LinearProgressViewStyle()) }
            }
        }
        .padding(.vertical, 10) // Bu VStack'e dikey padding
    }
}

// MARK: - Preview
struct ProfileEditView_Previews: PreviewProvider {
    static var previews: some View {
        let mockCustomerUser = User(uid: "custPreview123", email: "customer.preview@example.com", fullName: "Ayşe Kaya Preview", userType: .customer, phoneNumber: "5550001122")
        let mockCustomerSession = SessionManager()
        mockCustomerSession.currentUser = mockCustomerUser
        mockCustomerSession.isLoadingAuthState = false

        let mockPlumberUser = User(
            uid: "plumPreview123", email: "plumber.preview@example.com", fullName: "Veli Usta Preview", userType: .plumber,
            phoneNumber: "5551112233", companyName: "Preview Tesisat A.Ş.", expertise: ["water", "electricity"],
            serviceRegions: [ServiceRegion.ankara.rawValue, ServiceRegion.istanbulEurope.rawValue],
            bio: "15 yıllık deneyimli, güvenilir tesisat ustasıyım.", certificateUrl: "http://example.com/sample_cert.pdf",
            isApproved: true
        )
        let mockPlumberSessionForPlumber = SessionManager()
        mockPlumberSessionForPlumber.currentUser = mockPlumberUser
        mockPlumberSessionForPlumber.isLoadingAuthState = false
        
        return Group {
            ProfileEditView(currentUser: mockCustomerUser, sessionManager: mockCustomerSession)
                .previewDisplayName("Müşteri Düzenleme")

            ProfileEditView(currentUser: mockPlumberUser, sessionManager: mockPlumberSessionForPlumber)
                .previewDisplayName("Tesisatçı Düzenleme")
        }
    }
}
