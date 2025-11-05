//
//  PlumberDetailViewModel.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 4.06.2025.
//

import Foundation
import Combine

@MainActor
class PlumberDetailViewModel: ObservableObject {
    
    @Published var plumber: User // Görüntülenen tesisatçı
    
    @Published var reviews: [Review] = []
    @Published var isLoadingReviews = false
    @Published var reviewsErrorMessage: String?

 

    private let firestoreService: FirestoreService

    
    init(plumber: User, firestoreService: FirestoreService = .shared) {
        self.plumber = plumber
        self.firestoreService = firestoreService
        print("PlumberDetailViewModel initialized for: \(plumber.fullName)")
        
        fetchReviewsForPlumber() // Yorumları ve puanı çek/güncelle
        setupNotificationListener() // Puan güncellendiğinde tesisatçı bilgisini de yenilemek için
    }
    
    // MARK: - Data Fetching
    
    func fetchPlumberData() async { // Tesisatçının kendi verisini (puanı dahil) tazelemek için
        print("PlumberDetailViewModel: Refreshing plumber data for \(plumber.uid)...")
        do {
            if let refreshedPlumber = try await firestoreService.fetchUser(uid: plumber.uid) {
                self.plumber = refreshedPlumber
                print("PlumberDetailViewModel: Plumber data refreshed.")
            }
        } catch {
            print("HATA (Plumber Data Refresh - PlumberDetail): \(error.localizedDescription)")
        }
    }

    func fetchReviewsForPlumber() {
        isLoadingReviews = true
        reviewsErrorMessage = nil
        Task {
            do {
                self.reviews = try await firestoreService.fetchReviews(forPlumberId: plumber.uid)
                isLoadingReviews = false
                print("PlumberDetailViewModel: \(reviews.count) yorum çekildi for \(plumber.fullName).")
            } catch {
                isLoadingReviews = false
                self.reviewsErrorMessage = "Yorumlar yüklenirken bir hata oluştu."
                print("HATA (Yorumlar Çekme - PlumberDetail): \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Notification Listener for Rating Updates
    private var ratingUpdateCancellable: AnyCancellable?

    private func setupNotificationListener() {
        ratingUpdateCancellable = NotificationCenter.default.publisher(for: .plumberRatingUpdated)
            .compactMap { $0.userInfo?["plumberId"] as? String }
            .filter { [weak self] updatedPlumberId in
                guard let self = self else { return false }
                return self.plumber.uid == updatedPlumberId // Sadece bu ViewModel'in tesisatçısı güncellendiyse
            }
            .receive(on: DispatchQueue.main) // Ana thread'de çalıştır
            .sink { [weak self] updatedPlumberId in
                print("PlumberDetailViewModel: Rating updated notification received for current plumber \(updatedPlumberId). Refreshing plumber data...")
                Task {
                    await self?.fetchPlumberData() // Tesisatçının puanı vs. güncellenmiş olabilir, tüm User objesini çek
                    
                }
            }
        
    }
    
    deinit {
        ratingUpdateCancellable?.cancel()
        print("PlumberDetailViewModel deinitialized, rating listener cancelled.")
    }

    
}
