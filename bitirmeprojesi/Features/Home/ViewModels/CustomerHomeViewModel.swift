// Features/Home/ViewModels/CustomerHomeViewModel.swift
import Foundation
import Combine
import FirebaseFirestore

@MainActor
class CustomerHomeViewModel: ObservableObject {

    @Published var popularPlumbers: [User] = []
    @Published var isLoadingPopular = false
    @Published var errorMessagePopular: String? // Sadece popülerler için hata

    private let firestoreService: FirestoreService
    private var cancellables = Set<AnyCancellable>() // Notification listener için

    init(firestoreService: FirestoreService = .shared) {
            self.firestoreService = firestoreService
            print("CustomerHomeViewModel initialized")
            fetchPopularPlumbers()
            setupNotificationListener() // Bildirim dinleyiciyi başlat
        }

    func fetchPopularPlumbers() {
            isLoadingPopular = true
            errorMessagePopular = nil
            Task {
                do {
                    self.popularPlumbers = try await firestoreService.fetchPopularPlumbers(limit: 6, minRatingCount: 0)
                    isLoadingPopular = false
                } catch {
                    isLoadingPopular = false
                    self.errorMessagePopular = "Öne çıkan ustalar yüklenirken bir hata oluştu."
                    print("HATA (Popüler Ustalar): \(error.localizedDescription)")
                }
            }
        }
    private func setupNotificationListener() {
            NotificationCenter.default.publisher(for: .plumberRatingUpdated)
                .compactMap { notification -> String? in // Bildirimden plumberId'yi al
                    return notification.userInfo?["plumberId"] as? String
                }
                .receive(on: DispatchQueue.main) // Main thread'de çalıştır
                .sink { [weak self] updatedPlumberId in
                    guard let self = self else { return }
                    print("CustomerHomeViewModel: Plumber rating updated notification received for \(updatedPlumberId)")
                    
                    // Popüler tesisatçılar listesini kontrol et ve gerekirse güncelle
                    if let index = self.popularPlumbers.firstIndex(where: { $0.uid == updatedPlumberId }) {
                        Task {
                            print("CustomerHomeViewModel: Refreshing popular plumber \(updatedPlumberId)...")
                            if let updatedPlumber = try? await self.firestoreService.fetchUser(uid: updatedPlumberId) {
                                self.popularPlumbers[index] = updatedPlumber
                                print("CustomerHomeViewModel: Popular plumber \(updatedPlumberId) data updated in list.")
                            } else {
                                print("CustomerHomeViewModel: Could not fetch updated data for popular plumber \(updatedPlumberId).")
                            }
                        }
                    }
                    
                    
                }
                .store(in: &cancellables)
        }
        
        deinit {
           
            cancellables.forEach { $0.cancel() }
            print("CustomerHomeViewModel deinitialized and notification listener cancelled.")
        }
    }
