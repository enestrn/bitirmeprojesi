//
//  StorageService.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//

import Foundation
import FirebaseStorage // Firebase Storage için
import UIKit

enum StorageError: Error, LocalizedError {
    case failedToUpload(Error?)
    case failedToGetDownloadURL
    case noDataToUpload
    case compressionFailed
    case unknown

    var errorDescription: String? {
        switch self {
        case .failedToUpload(let underlyingError):
            return "Dosya yüklenirken hata oluştu: \(underlyingError?.localizedDescription ?? "Bilinmeyen yükleme hatası")"
        case .failedToGetDownloadURL:
            return "Dosya indirme bağlantısı alınamadı."
        case .noDataToUpload:
            return "Yüklenecek veri bulunamadı."
        case .compressionFailed:
            return "Resim sıkıştırılamadı."
        case .unknown:
            return "Bilinmeyen bir depolama hatası oluştu."
        }
    }
}

class StorageService {
    static let shared = StorageService()
    private let storage = Storage.storage() // Ana Storage referansı

    private init() {}

    // MARK: - PDF Yükleme
    /// Verilen PDF datasını Firebase Storage'a yükler ve indirme URL'sini döner.
    /// - Parameters:
    ///   - data: Yüklenecek PDF'in Data objesi.
    ///   - userId: Kullanıcının UID'si (dosya yolunu organize etmek için).
    ///   - fileName: Yüklenecek dosyanın adı (örn: "sertifika.pdf").
    ///   - progressHandler: Yükleme ilerlemesini takip etmek için opsiyonel bir closure.
    /// - Returns: Yüklenen dosyanın indirme URL'si.
    func uploadPDF(data: Data, userId: String, fileName: String, progressHandler: ((Double) -> Void)? = nil) async throws -> URL {

        let pdfPath = "certificates/\(userId)/\(fileName)"
        let storageRef = storage.reference().child(pdfPath)
        
        print("StorageService: PDF yükleniyor: \(pdfPath)")

        return try await withCheckedThrowingContinuation { continuation in
            let metadata = StorageMetadata()
            metadata.contentType = "application/pdf" // İçerik tipini belirtmek önemli

            let uploadTask = storageRef.putData(data, metadata: metadata) { (metadata, error) in
                if let error = error {
                    print("StorageService HATA: PDF yüklenemedi - \(error.localizedDescription)")
                    continuation.resume(throwing: StorageError.failedToUpload(error))
                    return
                }
                
                guard metadata != nil else {
                    print("StorageService HATA: Yükleme sonrası metadata alınamadı.")
                    continuation.resume(throwing: StorageError.failedToUpload(nil))
                    return
                }
                
                // Metadata alındı, şimdi indirme URL'sini al
                storageRef.downloadURL { (url, error) in
                    if let error = error {
                        print("StorageService HATA: İndirme URL'si alınamadı - \(error.localizedDescription)")
                        continuation.resume(throwing: StorageError.failedToGetDownloadURL)
                    } else if let downloadURL = url {
                        print("StorageService BAŞARI: PDF yüklendi ve URL alındı: \(downloadURL)")
                        continuation.resume(returning: downloadURL)
                    } else {
                        print("StorageService HATA: İndirme URL'si bilinmeyen bir nedenle alınamadı.")
                        continuation.resume(throwing: StorageError.failedToGetDownloadURL)
                    }
                }
            }
            
            if let progressHandler = progressHandler {
                uploadTask.observe(.progress) { snapshot in
                    guard let progress = snapshot.progress else { return }
                    let percentComplete = Double(progress.completedUnitCount) / Double(progress.totalUnitCount)
                    progressHandler(percentComplete)
                }
            }

        }
    }


    func uploadImage(image: UIImage, userId: String, pathComponent: String = "profile_pictures", quality: CGFloat = 0.75, progressHandler: ((Double) -> Void)? = nil) async throws -> URL {
        guard let imageData = image.jpegData(compressionQuality: quality) else {
            throw StorageError.compressionFailed
        }
        
        // Benzersiz bir dosya adı oluştur
        let fileName = UUID().uuidString + ".jpg"
        let imagePath = "\(pathComponent)/\(userId)/\(fileName)"
        let storageRef = storage.reference().child(imagePath)
        
        print("StorageService: Resim yükleniyor: \(imagePath)")

        return try await withCheckedThrowingContinuation { continuation in
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"

            let uploadTask = storageRef.putData(imageData, metadata: metadata) { (metadata, error) in
                if let error = error {
                    continuation.resume(throwing: StorageError.failedToUpload(error))
                    return
                }
                storageRef.downloadURL { (url, error) in
                    if let downloadURL = url {
                        continuation.resume(returning: downloadURL)
                    } else {
                        continuation.resume(throwing: StorageError.failedToGetDownloadURL)
                    }
                }
            }
            if let progressHandler = progressHandler {
                uploadTask.observe(.progress) { snapshot in
                    guard let progress = snapshot.progress else { return }
                    progressHandler(Double(progress.completedUnitCount) / Double(progress.totalUnitCount))
                }
            }
        }
    }
    
    /// Verilen Storage URL'sinden dosyayı siler.
    func deleteFile(atUrl url: URL) async throws {
        let storageRef = storage.reference(forURL: url.absoluteString)
        try await storageRef.delete()
        print("StorageService: Dosya başarıyla silindi: \(url.absoluteString)")
    }
    
    // Verilen Storage Path'inden dosyayı siler.
    func deleteFile(atPath path: String) async throws {
        let storageRef = storage.reference().child(path)
        try await storageRef.delete()
        print("StorageService: Dosya başarıyla silindi: \(path)")
    }
}
