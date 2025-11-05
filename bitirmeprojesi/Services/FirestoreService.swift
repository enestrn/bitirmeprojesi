//
//  FirestoreService.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//

import Foundation
import FirebaseFirestore

class FirestoreService {
    
    static let shared = FirestoreService() // Singleton instance
    private let db = Firestore.firestore() // Firestore veritabanı referansı
    
    private init() {} // Singleton için private initializer
    
    // MARK: - User Management
    
    /// Verilen User modelini Firestore'daki 'users' koleksiyonuna kaydeder.
    /// Kullanıcının UID'si doküman ID'si olarak kullanılır.
    func saveUser(user: User, uid: String) async throws {
        var userToSave = user
      
        
        do {
            try await db.collection("users").document(uid).setData(from: userToSave)
            print("FirestoreService: Kullanıcı başarıyla Firestore'a kaydedildi. UID: \(uid)")
        } catch {
            print("FirestoreService: Kullanıcı Firestore'a kaydedilirken hata: \(error.localizedDescription)")
            throw error
        }
    }
    
    /// Belirli bir UID'ye sahip kullanıcıyı Firestore'dan çeker.
    func fetchUser(uid: String) async throws -> User? {
        do {
            let document = try await db.collection("users").document(uid).getDocument()
            let user = try document.data(as: User.self)
            return user
        } catch {
            print("FirestoreService: Kullanıcı Firestore'dan çekilirken hata (UID: \(uid)): \(error.localizedDescription)")
            if let firestoreError = error as NSError?, firestoreError.code == FirestoreErrorCode.notFound.rawValue {
                return nil // Kullanıcı bulunamadı
            }
            throw error
        }
    }
    
    // MARK: - Update User
    /// Belirli bir kullanıcının Firestore'daki dokümanını günceller.
    /// Sadece gönderilen alanlar güncellenir.
    func updateUser(uid: String, data: [String: Any]) async throws {
        do {
            try await db.collection("users").document(uid).updateData(data)
            print("FirestoreService: Kullanıcı başarıyla güncellendi. UID: \(uid)")
        } catch {
            print("FirestoreService: Kullanıcı güncellenirken hata (UID: \(uid)): \(error.localizedDescription)")
            throw error
        }
    }

  
    func fetchPopularPlumbers(limit: Int = 6, minRatingCount: Int = 3) async throws -> [User] {
        print("FirestoreService: Popüler tesisatçılar çekiliyor (limit: \(limit), minRatingCount: \(minRatingCount))...")
        do {
            let querySnapshot = try await db.collection("users")
                .whereField("userType", isEqualTo: UserType.plumber.rawValue) // Sadece tesisatçılar
                .whereField("isApproved", isEqualTo: true)                   // Sadece onaylanmış olanlar
                .whereField("ratingCount", isGreaterThanOrEqualTo: minRatingCount) // Minimum değerlendirme sayısı
                .order(by: "averageRating", descending: true)                 // Ortalama puana göre azalan sırada
                .order(by: "ratingCount", descending: true)                   // Eşit puanlarda yorum sayısına göre (opsiyonel)
                .limit(to: limit)                                            // Belirtilen sayıda
                .getDocuments()
            
            // Dokümanları User modeline çevir
            // compactMap, decode edilemeyen veya hata veren dokümanları atlar.
            let plumbers = querySnapshot.documents.compactMap { document -> User? in
                try? document.data(as: User.self)
            }
            print("FirestoreService: \(plumbers.count) popüler tesisatçı çekildi.")
            return plumbers
        } catch {
            print("FirestoreService HATA: Popüler tesisatçılar çekilirken hata: \(error.localizedDescription)")
            throw error
        }
    }

    /// Tüm onaylanmış tesisatçıları çeker.
    /// - Returns: Onaylanmış tüm tesisatçıların bir dizisi.
    func fetchAllApprovedPlumbers() async throws -> [User] {
        print("FirestoreService: Tüm onaylanmış tesisatçılar çekiliyor...")
        do {
            let querySnapshot = try await db.collection("users")
                .whereField("userType", isEqualTo: UserType.plumber.rawValue) // Sadece tesisatçılar
                .whereField("isApproved", isEqualTo: true)                   // Sadece onaylanmış olanlar
                .getDocuments()
                
            let plumbers = querySnapshot.documents.compactMap { document -> User? in
                try? document.data(as: User.self)
            }
            print("FirestoreService: \(plumbers.count) onaylanmış tesisatçı çekildi.")
            return plumbers
        } catch {
            print("FirestoreService HATA: Tüm onaylanmış tesisatçılar çekilirken hata: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - City Fetching

    /// Belirli bir uzmanlık alanına hizmet veren onaylanmış tesisatçıların bulunduğu şehirleri çeker.
    /// - Parameter expertise: Filtrelenecek uzmanlık alanı. Eğer nil ise tüm onaylı tesisatçıların şehirlerini getirir.
    /// - Returns: Benzersiz ve sıralanmış şehir adlarının bir dizisi.
    func fetchServiceRegions(forExpertise expertise: Expertise? = nil) async throws -> [String] {
        print("FirestoreService: Şehirler çekiliyor \(expertise != nil ? "için: \(expertise!.rawValue)" : " (tüm uzmanlıklar)")...")
        var query: Query = db.collection("users")
                .whereField("userType", isEqualTo: UserType.plumber.rawValue)
                .whereField("isApproved", isEqualTo: true)


        if let specificExpertise = expertise {
                query = query.whereField("expertise", arrayContains: specificExpertise.rawValue)
            }
        
       

        do {
                let querySnapshot = try await query.getDocuments()
                print("FirestoreService (fetchServiceRegions): Sorgu sonucu \(querySnapshot.documents.count) doküman içeriyor.")
                
                var regionsSet = Set<String>() // rawValue'ları tutacak
                for document in querySnapshot.documents {
                    let data = document.data()
                    // "serviceRegions" alanını oku
                    if let serviceRegionsArray = data["serviceRegions"] as? [String] {
                        serviceRegionsArray.forEach { regionsSet.insert($0) }
                    }
                }
                
                let sortedRegions = Array(regionsSet).sorted() // rawValue'ları sırala
                print("FirestoreService: Ayıklanan ve sıralanan \(sortedRegions.count) hizmet bölgesi (rawValue): \(sortedRegions)")
                return sortedRegions // rawValue dizisini döndür
            } catch {
            print("FirestoreService HATA: Şehirler çekilirken hata: \(error.localizedDescription)")
            throw error
        }
    }
    
    func fetchPlumbers(forExpertise expertise: Expertise) async throws -> [User] {
        print("FirestoreService: Tesisatçılar çekiliyor (sadece uzmanlığa göre): \(expertise.displayName)")

        let query: Query = db.collection("users")
            .whereField("userType", isEqualTo: UserType.plumber.rawValue)
            .whereField("isApproved", isEqualTo: true)
            .whereField("expertise", arrayContains: expertise.rawValue) // SADECE UZMANLIK FİLTRESİ
            .order(by: "averageRating", descending: true) // Ana sıralama

        do {
            let querySnapshot = try await query.getDocuments()
            let plumbers = querySnapshot.documents.compactMap { try? $0.data(as: User.self) }
            print("FirestoreService: \(plumbers.count) tesisatçı çekildi (uzmanlığa göre).")
            return plumbers
        } catch {
            print("FirestoreService HATA: Tesisatçılar (uzmanlığa göre) çekilirken: \(error.localizedDescription)")
            // Olası İndeks: users üzerinde userType(ASC), isApproved(ASC), expertise(ARRAY_CONTAINS), averageRating(DESC)
            throw error
        }
    }
    
    func fetchAppointmentById(_ appointmentId: String) async throws -> Appointment? {
        print("FirestoreService: Randevu çekiliyor ID: \(appointmentId)")
        do {
            let documentSnapshot = try await db.collection("appointments").document(appointmentId).getDocument()
            
            // Doküman var mı ve decode edilebiliyor mu kontrol et
            if documentSnapshot.exists {
                let appointment = try documentSnapshot.data(as: Appointment.self)
                print("FirestoreService: Randevu başarıyla çekildi. ID: \(appointmentId)")
                return appointment
            } else {
                print("FirestoreService: Randevu bulunamadı. ID: \(appointmentId)")
                return nil // Doküman yoksa nil dön
            }
        } catch {
            // Decode hatası veya başka bir Firestore hatası
            print("FirestoreService HATA: Randevu çekilirken hata (ID: \(appointmentId)): \(error.localizedDescription)")
            
            throw error // Diğer hataları fırlat
        }
    }
    
    func createAppointment(appointment: Appointment) async throws {
        do {
            var appointmentToSave = appointment
            
            _ = try db.collection("appointments").addDocument(from: appointmentToSave) // _ ile referansı görmezden gel
            print("FirestoreService: Randevu talebi başarıyla oluşturuldu ve Firestore'a kaydedildi.")

        } catch {
            print("FirestoreService HATA: Randevu oluşturulurken hata: \(error.localizedDescription)")
            throw error
        }
    }
    
    func fetchAppointments(
        forUserId userId: String,
        asUserRole userRole: UserType,
        statusFilter: AppointmentStatus? = nil,
        sortByDateDescending: Bool = true
    ) async throws -> [Appointment] {
        
        var queryDescription = "Randevular çekiliyor: UserID \(userId), Rol: \(userRole.rawValue)"
        if let status = statusFilter { queryDescription += ", Durum: \(status.rawValue)" }
        print("FirestoreService: \(queryDescription)")

        var query: Query = db.collection("appointments")

        // Kullanıcı rolüne göre hangi alanı filtreleyeceğimizi belirle
        let idField = (userRole == .customer) ? "customerId" : "plumberId"
        query = query.whereField(idField, isEqualTo: userId)

        // Durum filtresi varsa uygula
        if let status = statusFilter {
            query = query.whereField("status", isEqualTo: status.rawValue)
        }
        
        
        if sortByDateDescending {
            query = query.order(by: "requestedDateTime", descending: true)
        } else {
            query = query.order(by: "requestedDateTime", descending: false)
        }
        

        do {
            let querySnapshot = try await query.getDocuments()
                
            let appointments = querySnapshot.documents.compactMap { document -> Appointment? in
                try? document.data(as: Appointment.self)
            }
            print("FirestoreService: \(appointments.count) randevu çekildi.")
            return appointments
        } catch {
            print("FirestoreService HATA: Randevular çekilirken hata: \(error.localizedDescription)")
            
            throw error
        }
    }

    /// Bir randevu dokümanındaki belirli alanları günceller.
    /// - Parameters:
    ///   - appointmentId: Güncellenecek randevunun doküman ID'si.
    ///   - data: Güncellenecek alanları ve yeni değerlerini içeren bir dictionary.
    func updateAppointment(appointmentId: String, data: [String: Any]) async throws {
        print("FirestoreService: Randevu güncelleniyor ID: \(appointmentId), Data: \(data)")
        // Her zaman updatedAt alanını da güncelle
        var dataToUpdate = data
        dataToUpdate["updatedAt"] = FieldValue.serverTimestamp()
        
        do {
            try await db.collection("appointments").document(appointmentId).updateData(dataToUpdate)
            print("FirestoreService: Randevu başarıyla güncellendi. ID: \(appointmentId)")
        } catch {
            print("FirestoreService HATA: Randevu güncellenirken hata (ID: \(appointmentId)): \(error.localizedDescription)")
            throw error
        }
    }

    func submitReview(review: Review) async throws {
        
        
        print("FirestoreService: Değerlendirme gönderiliyor: Puan \(review.rating), Yorum: \(review.comment ?? "Yok")")
        do {
            
            var reviewToSave = review
            reviewToSave.id = nil // Firestore'un yeni ID üretmesini sağlamak için (güvenli yol)

            _ = try db.collection("reviews").addDocument(from: reviewToSave)
            print("FirestoreService: Değerlendirme başarıyla Firestore'a kaydedildi.")
            
            
            
        } catch {
            print("FirestoreService HATA: Değerlendirme gönderilirken hata: \(error.localizedDescription)")
            throw error
        }
    }

    /// Belirli bir tesisatçı için tüm değerlendirmeleri çeker.
    /// En yeni değerlendirmeler en üste gelecek şekilde sıralar.
    func fetchReviews(forPlumberId plumberId: String) async throws -> [Review] {
        print("FirestoreService: Tesisatçı (\(plumberId)) için değerlendirmeler çekiliyor...")
        do {
            let querySnapshot = try await db.collection("reviews")
                .whereField("plumberId", isEqualTo: plumberId)
                .order(by: "createdAt", descending: true)
                .getDocuments()
                
            let reviews = querySnapshot.documents.compactMap { document -> Review? in
                try? document.data(as: Review.self)
            }
            print("FirestoreService: \(reviews.count) adet değerlendirme çekildi.")
            return reviews
        } catch {
            print("FirestoreService HATA: Değerlendirmeler çekilirken hata: \(error.localizedDescription)")
            // İNDEKS HATASI VARSA BURADA GÖRÜNÜR
            // Gerekli indeks: reviews üzerinde plumberId (ASC), createdAt (DESC)
            throw error
        }
    }
    func deleteAppointment(appointmentId: String) async throws {
            print("FirestoreService: Randevu siliniyor, ID: \(appointmentId)")
            do {
                try await db.collection("appointments").document(appointmentId).delete()
                print("FirestoreService: Randevu başarıyla Firestore'dan silindi. ID: \(appointmentId)")
            } catch {
                print("FirestoreService HATA: Randevu silinirken hata (ID: \(appointmentId)): \(error.localizedDescription)")
                throw error // Hatanın yukarı katmanlara iletilmesi için fırlat
            }
        }

    
    
}
