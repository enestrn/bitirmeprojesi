//  FilteredPlumbersViewModel.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//  Güncellendi: 09.06.2025

import Foundation
import Combine

@MainActor
class FilteredPlumbersViewModel: ObservableObject {
    
    @Published var plumbers: [User] = [] // UI'da gösterilecek son filtrelenmiş liste
    @Published private var plumbersFetchedByExpertise: [User] = [] // Sadece uzmanlığa göre çekilenler

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchText: String = ""

    let selectedExpertise: Expertise
    let selectedRegion: ServiceRegion?

    private let firestoreService: FirestoreService
    private var cancellables = Set<AnyCancellable>()

    init(selectedExpertise: Expertise, selectedRegion: ServiceRegion?, firestoreService: FirestoreService = .shared) {
        self.selectedExpertise = selectedExpertise
        self.selectedRegion = selectedRegion
        self.firestoreService = firestoreService
        
        var logMessage = "FilteredPlumbersViewModel initialized for expertise: \(selectedExpertise.displayName)"
        if let region = selectedRegion {
            logMessage += ", region: \(region.displayName)"
        } else {
            logMessage += ", region: Tüm Bölgeler"
        }
        print(logMessage)
        
        setupFilteringPipeline()
        fetchPlumbersByExpertiseAndFilterByRegion()
    }

    /// Firestore'dan sadece uzmanlığa göre çekim yapılır, bölge ve arama client-side filtrelenir.
    private func fetchPlumbersByExpertiseAndFilterByRegion() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                let fetchedByExpertise = try await firestoreService.fetchPlumbers(forExpertise: selectedExpertise)
                self.plumbersFetchedByExpertise = fetchedByExpertise
                isLoading = false
                
                if fetchedByExpertise.isEmpty {
                    print("FilteredPlumbersViewModel: Seçilen uzmanlık için tesisatçı bulunamadı.")
                }
            } catch {
                isLoading = false
                self.errorMessage = "Tesisatçılar yüklenirken bir hata oluştu."
                print("HATA (FilteredPlumbersViewModel - fetchPlumbersByExpertiseAndFilterByRegion): \(error.localizedDescription)")
            }
        }
    }

    /// Uzmanlık, bölge ve arama metnine göre filtreleme yapar
    private func setupFilteringPipeline() {
        Publishers.CombineLatest3($plumbersFetchedByExpertise, Just(selectedRegion), $searchText)
            .map { plumbersFromExpertise, regionFilter, searchTextValue -> [User] in
                var filteredList = plumbersFromExpertise

                // Adım 1: Bölgeye göre filtrele
                if let selectedReg = regionFilter {
                    filteredList = filteredList.filter { plumber in
                        plumber.serviceRegions?.contains(selectedReg.rawValue) ?? false
                    }
                }

                // Adım 2: Arama metnine göre filtrele
                if !searchTextValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let lowercasedSearchText = searchTextValue.lowercased()
                    filteredList = filteredList.filter { plumber in
                        let nameContains = plumber.fullName.lowercased().contains(lowercasedSearchText)
                        let companyContains = plumber.companyName?.lowercased().contains(lowercasedSearchText) ?? false
                        return nameContains || companyContains
                    }
                }

                // Son sıralama (isme göre)
                return filteredList.sorted { $0.fullName.lowercased() < $1.fullName.lowercased() }
            }
            .receive(on: DispatchQueue.main)
            .assign(to: \.plumbers, on: self)
            .store(in: &cancellables)
    }

    /// Yenileme işlemi (örneğin .refreshable)
    func refreshPlumbersData() {
        fetchPlumbersByExpertiseAndFilterByRegion()
    }
}
