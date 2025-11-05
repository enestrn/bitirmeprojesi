//
//  User.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 29.05.2025.
//
import Foundation
import FirebaseFirestore // Timestamp için



struct User: Codable, Identifiable {
    @DocumentID var id: String?         // Firestore'dan otomatik gelen doküman ID'si
    var uid: String                     // Firebase Auth UID'si, bu zorunlu
    var email: String
    var fullName: String
    var userType: UserType              // UserType enum'ı
    
    var phoneNumber: String?
    var profileImageUrl: String?
    var createdAt: Timestamp?
    var updatedAt: Timestamp?
    var fcmToken: String?               // Firebase Cloud Messaging Token'ı

    // Tesisatçıya Özel Alanlar
    var companyName: String?
    var expertise: [String]?            // [Expertise.rawValue]
    var serviceRegions: [String]?       // [ServiceRegion.rawValue]
    var bio: String?
    var certificateUrl: String?
    var averageRating: Double?
    var ratingCount: Int?
    var isApproved: Bool?               // Sadece tesisatçı için
    var isAvailable: Bool?              // Sadece tesisatçı için
    var workingHours: String?           // Sadece tesisatçı için

    // Müşteriye Özel Alanlar
    var defaultAddress: Address?        // Address struct'ı

    // MARK: - Computed Properties
    var expertiseEnumArray: [Expertise] {
        return expertise?.compactMap { Expertise(rawValue: $0) } ?? []
    }
    
    var serviceRegionsEnumArray: [ServiceRegion] {
        return serviceRegions?.compactMap { ServiceRegion(rawValue: $0) } ?? []
    }
    
    var stableId: String {
        return id ?? uid
    }

    // MARK: - Initializers
    init(id: String? = nil,
         uid: String,
         email: String,
         fullName: String,
         userType: UserType,
         phoneNumber: String? = nil,
         profileImageUrl: String? = nil,
         createdAt: Timestamp? = Timestamp(date: Date()),
         updatedAt: Timestamp? = Timestamp(date: Date()), // Başlangıçta createdAt ile aynı olabilir
         fcmToken: String? = nil, // YENİ PARAMETRE
         companyName: String? = nil,
         expertise: [String]? = nil,
         serviceRegions: [String]? = nil,
         bio: String? = nil,
         certificateUrl: String? = nil,
         averageRating: Double? = 0.0, // Varsayılan değerler
         ratingCount: Int? = 0,        // Varsayılan değerler
         isApproved: Bool? = nil,      // Rol'e göre init içinde ayarlanacak
         isAvailable: Bool? = nil,     // Rol'e göre init içinde ayarlanacak
         workingHours: String? = nil,  // Rol'e göre init içinde ayarlanacak
         defaultAddress: Address? = nil) {
        
        self.id = id
        self.uid = uid
        self.email = email
        self.fullName = fullName
        self.userType = userType
        self.phoneNumber = phoneNumber
        self.profileImageUrl = profileImageUrl
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt // Eğer nil ise createdAt'i ata
        self.fcmToken = fcmToken

        // Tesisatçıya özel veya genel olabilecek alanlar
        self.companyName = companyName
        self.expertise = expertise
        self.serviceRegions = serviceRegions
        self.bio = bio
        self.certificateUrl = certificateUrl
        self.averageRating = averageRating
        self.ratingCount = ratingCount
        
        // Sadece tesisatçı için anlamlı alanlar
        if userType == .plumber {
            self.isApproved = isApproved ?? false // Tesisatçı için varsayılan false
            self.isAvailable = isAvailable ?? true  // Tesisatçı için varsayılan true
            self.workingHours = workingHours
        } else { // Müşteri ise bu alanlar nil olmalı
            self.isApproved = nil
            self.isAvailable = nil
            self.workingHours = nil
        }
        
        self.defaultAddress = defaultAddress
    }

    // Boş (default) initializer
    init() {
        self.id = nil
        self.uid = ""
        self.email = ""
        self.fullName = ""
        self.userType = .customer // Varsayılan
        self.phoneNumber = nil
        self.profileImageUrl = nil
        self.createdAt = Timestamp(date: Date())
        self.updatedAt = Timestamp(date: Date())
        self.fcmToken = nil // YENİ
        self.companyName = nil
        self.expertise = nil
        self.serviceRegions = nil
        self.bio = nil
        self.certificateUrl = nil
        self.averageRating = 0.0
        self.ratingCount = 0
        self.isApproved = nil
        self.isAvailable = nil
        self.workingHours = nil
        self.defaultAddress = nil
    }
    
    // Placeholder fonksiyonu da güncellendi
    static func emptyPlaceholder() -> User {
        return User(
            uid: "placeholder_uid",
            email: "placeholder@example.com",
            fullName: "Bilinmeyen Kullanıcı",
            userType: .customer, // Varsayılan
            fcmToken: nil // YENİ
        )
    }
}


struct Address: Codable {
    var street: String?
    var city: String?
    var postalCode: String?
    var country: String?
    var latitude: Double?
    var longitude: Double?
}
