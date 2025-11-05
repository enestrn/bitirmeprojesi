// Features/Profile/ViewModels/ProfileEditViewModel.swift
import Foundation
import FirebaseFirestore
import Combine
import SwiftUI // UIImage için
import PhotosUI // PhotosPickerItem için (iOS 16+)
import FirebaseStorage

@MainActor
class ProfileEditViewModel: ObservableObject {

    // MARK: - Published Properties (Düzenlenebilir Alanlar)
    @Published var fullName: String
    @Published var phoneNumber: String
    
    // Tesisatçıya özel alanlar
    @Published var companyName: String
    @Published var selectedExpertise: [Expertise]
    @Published var selectedServiceRegions: [ServiceRegion]
    @Published var bio: String
    @Published var workingHours: String
    
    // Profil Resmi ile İlgili
    @Published var selectedProfileUIImage: UIImage?      // Kullanıcının galeriden seçtiği yeni UIImage
    @Published var currentProfileImageUrlString: String? // Firestore'dan gelen mevcut resmin URL'si
    @Published var isUploadingProfileImage = false
    
    // Sertifika ile İlgili
    @Published var selectedCertificateData: Data?
    @Published var selectedCertificateFileName: String?
    @Published var existingCertificateUrlString: String?
    @Published var certificateUploadProgress: Double = 0
    @Published var isUploadingCertificate = false

    // Genel State Properties
    @Published var isLoading = false // Genel kaydetme işlemi için
    @Published var errorMessage: String?
    @Published var updateSuccessful = false

    // MARK: - Diğer Properties
    let userType: UserType
    private let originalUser: User
    let allExpertiseOptions: [Expertise] = Expertise.allCases
    let allServiceRegionOptions: [ServiceRegion] = ServiceRegion.allCases

    // MARK: - Services & Managers
    private let firestoreService: FirestoreService
    private let storageService: StorageService
    private let sessionManager: SessionManager

    init(currentUser: User, sessionManager: SessionManager,
         firestoreService: FirestoreService = .shared, storageService: StorageService = .shared) {
        self.originalUser = currentUser
        self.userType = currentUser.userType
        self.sessionManager = sessionManager
        self.firestoreService = firestoreService
        self.storageService = storageService

        self.fullName = currentUser.fullName
        self.phoneNumber = currentUser.phoneNumber ?? ""
        self.currentProfileImageUrlString = currentUser.profileImageUrl
        
        if currentUser.userType == .plumber {
            self.companyName = currentUser.companyName ?? ""
            self.selectedExpertise = currentUser.expertiseEnumArray
            self.selectedServiceRegions = currentUser.serviceRegionsEnumArray
            self.bio = currentUser.bio ?? ""
            self.workingHours = currentUser.workingHours ?? ""
            self.existingCertificateUrlString = currentUser.certificateUrl
        } else {
            self.companyName = ""; self.selectedExpertise = []; self.selectedServiceRegions = []
            self.bio = ""; self.workingHours = ""; self.existingCertificateUrlString = nil
        }
        print("ProfileEditViewModel initialized for user: \(currentUser.fullName)")
    }

    // MARK: - Image & Certificate Processing
    
    func processSelectedPhotoItem(_ newItem: PhotosPickerItem?) async {
        guard let item = newItem else {
            self.selectedProfileUIImage = nil; return
        }
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                if let uiImage = UIImage(data: data) {
                    self.selectedProfileUIImage = uiImage
                    self.errorMessage = nil
                    print("ProfileEditViewModel: Yeni profil resmi seçildi.")
                } else {
                    self.selectedProfileUIImage = nil; self.errorMessage = "Seçilen dosya geçerli bir resim değil."
                }
            } else {
                self.selectedProfileUIImage = nil; self.errorMessage = "Resim verisi alınamadı."
            }
        } catch {
            self.selectedProfileUIImage = nil; self.errorMessage = "Resim işlenirken hata: \(error.localizedDescription)"
        }
    }
    
    func certificateSelected(url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            errorMessage = "Sertifika dosyasına erişim izni alınamadı."; return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let fileData = try Data(contentsOf: url)
            self.selectedCertificateData = fileData
            self.selectedCertificateFileName = url.lastPathComponent
            self.errorMessage = nil
            print("Sertifika seçildi: \(url.lastPathComponent)")
        } catch {
            self.selectedCertificateData = nil; self.selectedCertificateFileName = nil
            self.errorMessage = "Seçilen sertifika okunamadı: \(error.localizedDescription)"
        }
    }

    // MARK: - Save Changes
    func saveChanges() {
        guard let currentAuthUID = sessionManager.currentUserSession?.uid else {
            errorMessage = "Oturum hatası, kullanıcı kimliği bulunamadı."; return
        }
        
        isLoading = true; errorMessage = nil; updateSuccessful = false
        isUploadingProfileImage = false; isUploadingCertificate = false; certificateUploadProgress = 0

        Task {
            var newProfilePicUrlToSave: String? = self.currentProfileImageUrlString
            var newCertUrlToSave: String? = self.existingCertificateUrlString

            do {
                // 1. Yeni Profil Resmi Yükleme
                if let imageToUpload = selectedProfileUIImage {
                    isUploadingProfileImage = true
                    if let oldUrlString = self.currentProfileImageUrlString, let oldUrl = URL(string: oldUrlString) {
                        try? await storageService.deleteFile(atUrl: oldUrl)
                    }
                    let downloadURL = try await storageService.uploadImage(image: imageToUpload, userId: currentAuthUID, pathComponent: "profile_pictures")
                    newProfilePicUrlToSave = downloadURL.absoluteString
                    isUploadingProfileImage = false
                }

                // 2. Yeni Sertifika Yükleme
                if let certData = selectedCertificateData, let certFileName = selectedCertificateFileName {
                    isUploadingCertificate = true
                    if let oldUrlString = self.existingCertificateUrlString, let oldUrl = URL(string: oldUrlString) {
                        try? await storageService.deleteFile(atUrl: oldUrl)
                    }
                    let downloadURL = try await storageService.uploadPDF(data: certData, userId: currentAuthUID, fileName: certFileName, progressHandler: { self.certificateUploadProgress = $0 })
                    newCertUrlToSave = downloadURL.absoluteString
                    isUploadingCertificate = false
                }
                
                // 3. Firestore için güncellenecek verileri hazırla
                var updatedUserData: [String: Any] = [
                    "fullName": fullName,
                    "phoneNumber": phoneNumber.isEmpty ? FieldValue.delete() : phoneNumber,
                    "updatedAt": FieldValue.serverTimestamp()
                ]
                
                // Profil resmi URL'si (değişmişse veya silinmişse)
                if newProfilePicUrlToSave != self.currentProfileImageUrlString {
                    updatedUserData["profileImageUrl"] = newProfilePicUrlToSave ?? FieldValue.delete()
                }

                if userType == .plumber {
                    updatedUserData["companyName"] = companyName.isEmpty ? FieldValue.delete() : companyName
                    updatedUserData["expertise"] = selectedExpertise.map { $0.rawValue }
                    updatedUserData["bio"] = bio.isEmpty ? FieldValue.delete() : bio
                    updatedUserData["workingHours"] = workingHours.isEmpty ? FieldValue.delete() : workingHours
                    
                    if selectedServiceRegions.isEmpty {
                        updatedUserData["serviceRegions"] = FieldValue.delete()
                    } else {
                        updatedUserData["serviceRegions"] = selectedServiceRegions.map { $0.rawValue }
                    }

                    if newCertUrlToSave != self.existingCertificateUrlString {
                        updatedUserData["certificateUrl"] = newCertUrlToSave ?? FieldValue.delete()
                    }
                }
                
               
                let hasMeaningfulUpdate = updatedUserData.keys.contains(where: { $0 != "updatedAt" })

                if hasMeaningfulUpdate {
                    try await firestoreService.updateUser(uid: currentAuthUID, data: updatedUserData)
                    print("Profil Firestore'da başarıyla güncellendi.")
                } else {
                    print("Firestore'da güncellenecek anlamlı bir metin veya URL değişikliği bulunamadı.")
                }
                
                // 5. SessionManager'daki currentUser'ı ve lokal state'leri güncelle
                if let updatedUserFromDB = try? await firestoreService.fetchUser(uid: currentAuthUID) {
                    sessionManager.currentUser = updatedUserFromDB
                    self.currentProfileImageUrlString = updatedUserFromDB.profileImageUrl
                    self.existingCertificateUrlString = updatedUserFromDB.certificateUrl
                    print("SessionManager'daki kullanıcı ve lokal URL'ler güncellendi.")
                }
                
                self.selectedProfileUIImage = nil // Seçilen resmi temizle
                self.selectedCertificateData = nil // Seçilen sertifikayı temizle
                self.selectedCertificateFileName = nil

                isLoading = false
                updateSuccessful = true
            } catch {
                isLoading = false; isUploadingProfileImage = false; isUploadingCertificate = false
                errorMessage = "Profil güncellenirken bir hata oluştu: \(error.localizedDescription)"
                print("Profil güncelleme hatası: \(error.localizedDescription)")
                updateSuccessful = false
            }
        }
    }
    
    // MARK: - Selection Toggles
    func toggleExpertiseSelection(_ expertise: Expertise) {
        if selectedExpertise.contains(expertise) {
            selectedExpertise.removeAll { $0 == expertise }
        } else {
            selectedExpertise.append(expertise)
        }
    }

    func toggleServiceRegionSelection(_ region: ServiceRegion) {
        if selectedServiceRegions.contains(region) {
            selectedServiceRegions.removeAll { $0 == region }
        } else {
            selectedServiceRegions.append(region)
        }
    }
    
    // MARK: - Certificate Deletion
    func removeExistingCertificate() async {
        guard let currentAuthUID = sessionManager.currentUserSession?.uid,
              let certUrlString = existingCertificateUrlString,
              let certUrl = URL(string: certUrlString) else {
            errorMessage = "Silinecek sertifika bulunamadı veya oturum hatası."; return
        }

        isLoading = true; errorMessage = nil
        do {
            try await storageService.deleteFile(atUrl: certUrl) // Storage'dan sil
            let updateData: [String: Any] = ["certificateUrl": FieldValue.delete(), "updatedAt": FieldValue.serverTimestamp()]
            try await firestoreService.updateUser(uid: currentAuthUID, data: updateData) // Firestore'dan sil
            
            self.existingCertificateUrlString = nil // Lokal state'i güncelle
          
            self.selectedCertificateData = nil
            self.selectedCertificateFileName = nil
            
            if let updatedUserFromDB = try? await firestoreService.fetchUser(uid: currentAuthUID) {
                sessionManager.currentUser = updatedUserFromDB // SessionManager'ı güncelle
            }
            print("Mevcut sertifika başarıyla silindi.")
        } catch {
            errorMessage = "Sertifika silinirken hata: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    // Opsiyonel: Profil resmini kaldırmak için bir fonksiyon
    func removeProfileImage() async {
        guard let currentAuthUID = sessionManager.currentUserSession?.uid,
              let profileUrlString = currentProfileImageUrlString,
              let profileUrl = URL(string: profileUrlString) else {
            errorMessage = "Kaldırılacak profil resmi bulunamadı veya oturum hatası."; return
        }
        
        isLoading = true; errorMessage = nil
        do {
            try await storageService.deleteFile(atUrl: profileUrl) // Storage'dan sil
            let updateData: [String: Any] = ["profileImageUrl": FieldValue.delete(), "updatedAt": FieldValue.serverTimestamp()]
            try await firestoreService.updateUser(uid: currentAuthUID, data: updateData) // Firestore'dan sil
            
            self.currentProfileImageUrlString = nil // Lokal state'i güncelle
            self.selectedProfileUIImage = nil // Eğer yeni bir resim seçilmişse onu da temizle
            
            if let updatedUserFromDB = try? await firestoreService.fetchUser(uid: currentAuthUID) {
                sessionManager.currentUser = updatedUserFromDB // SessionManager'ı güncelle
            }
            print("Profil resmi başarıyla kaldırıldı.")
        } catch {
            errorMessage = "Profil resmi kaldırılırken hata: \(error.localizedDescription)"
        }
        isLoading = false
    }
}
