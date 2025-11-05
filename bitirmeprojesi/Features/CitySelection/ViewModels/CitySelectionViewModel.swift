// Features/CitySelection/ViewModels/CitySelectionViewModel.swift
import Foundation
import Combine

@MainActor
class CitySelectionViewModel: ObservableObject {
    @Published var availableServiceRegions: [ServiceRegion] = [] // Artık ServiceRegion enum dizisi
    @Published var isLoading = false
    @Published var errorMessage: String?

    let selectedExpertise: Expertise // Bir önceki ekrandan gelen kategori

    private let firestoreService: FirestoreService

    init(selectedExpertise: Expertise, firestoreService: FirestoreService = .shared) {
        self.selectedExpertise = selectedExpertise
        self.firestoreService = firestoreService
        print("CitySelectionViewModel initialized for expertise: \(selectedExpertise.displayName)")
        fetchAvailableServiceRegions() // Fonksiyon adını değiştirelim
    }

    func fetchAvailableServiceRegions() { // Fonksiyon adını değiştirelim
        isLoading = true
        errorMessage = nil
        Task {
            do {
                let regionRawValues = try await firestoreService.fetchServiceRegions(forExpertise: selectedExpertise)
                // Dönen rawValue stringlerini ServiceRegion enum'ına çevir
                self.availableServiceRegions = regionRawValues.compactMap { ServiceRegion(rawValue: $0) }
                
                if self.availableServiceRegions.isEmpty {
                    print("Bu uzmanlık alanında hizmet veren bölge bulunamadı: \(selectedExpertise.displayName)")
                }
                isLoading = false
            } catch {
                isLoading = false
                self.errorMessage = "Şehirler yüklenirken bir hata oluştu."
                print("HATA (Şehirler Yükleme - \(selectedExpertise.displayName)): \(error.localizedDescription)")
            }
        }
    }
}
