//
//  PendingAppointmentRow.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 6.06.2025.
//

import SwiftUI
import FirebaseFirestore // Timestamp extension'ı için (dateValue)

struct PendingAppointmentRow: View {
    let appointment: Appointment

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                
                                Group {
                                    if let imageUrlString = appointment.customerProfileImageUrl, let url = URL(string: imageUrlString) {
                                        AsyncImage(url: url) { phase in
                                            switch phase {
                                            case .empty:
                                                ProgressView()
                                                    .frame(width: 45, height: 45)
                                                    .background(Color.gray.opacity(0.1))
                                                    .clipShape(Circle())
                                            case .success(let image):
                                                image.resizable().aspectRatio(contentMode: .fill)
                                                    .frame(width: 45, height: 45).clipShape(Circle())
                                                    .overlay(Circle().stroke(Color.gray.opacity(0.1), lineWidth: 0.5))
                                            case .failure:
                                                defaultProfileImageView // Hata durumunda placeholder
                                            @unknown default:
                                                EmptyView()
                                            }
                                        }
                                    } else {
                                        defaultProfileImageView // URL yoksa placeholder
                                    }
                                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(appointment.customerName)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    // Talep Edilen Tarih ve Saat
                    Text("Talep: \(appointment.requestedDateTime.dateValue(), formatter: itemDateFormatter)")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                }
                Spacer()
                Image(systemName: "chevron.right") // Detaya gitmek için gösterge
                    .foregroundColor(.gray.opacity(0.7))
            }
            
            Divider().padding(.vertical, 4)

            // Sorun Açıklaması (Kısa Bir Özet)
            Text("Sorun: \(appointment.problemDescription)")
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2) // En fazla iki satır göster
                .truncationMode(.tail)

            // Adres Bilgisi (Şehir veya Sokak)
            if let city = appointment.address.city, !city.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundColor(.secondary)
                    Text(city)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    if let street = appointment.address.street, !street.isEmpty {
                        Text("- \(street.prefix(20))...") // Sokağın ilk 20 karakteri
                            .font(.caption2)
                            .foregroundColor(.gray)
                            .lineLimit(1)
                    }
                }
            }
            
            // Opsiyonel: Hizmet Türü
            if let serviceType = appointment.serviceType, !serviceType.isEmpty {
                Text("Hizmet: \(serviceType)")
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 10) // Satırın üstüne ve altına padding
    }
    // Placeholder profil resmi için yardımcı View
        private var defaultProfileImageView: some View {
            Image(systemName: "person.circle.fill")
                .resizable().scaledToFit().frame(width: 45, height: 45)
                .foregroundColor(.gray.opacity(0.5)).clipShape(Circle())
        }
    }


// Tarih formatlamak için yardımcı bir DateFormatter
private let itemDateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium // Örn: 1 Haz 2024
    formatter.timeStyle = .short  // Örn: 14:30
    formatter.locale = Locale(identifier: "tr_TR") // Türkçe format için
    return formatter
}()

// MARK: - Preview
struct PendingAppointmentRow_Previews: PreviewProvider {
    static var previews: some View {
        // İlk mock randevu
        let mockAddress1 = Address(street: "Uzun bir cadde adı ve numara bilgisi burada yer alacak", city: "Örnekşehir", postalCode: "34000")
        let mockAppointment1 = Appointment(
            id: "prevAppt1",
            customerId: "custPrev1",
            plumberId: "plumPrev1",
            customerName: "Ali Veli Müşterioğlu",
            plumberName: "Ayşe Usta",
            customerProfileImageUrl: nil,
            serviceType: "Kombi Bakımı",
            problemDescription: "Kombimden garip sesler geliyor ve yeterince ısıtmıyor gibi. Acil bakılması gerekiyor lütfen.",
            address: mockAddress1,
            requestedDateTime: Timestamp(date: Date().addingTimeInterval(86400 * 2)), // 2 gün sonrası
            status: .pending,
            createdAt: Timestamp(date: Date())
        )
        
        // İkinci mock randevu (farklı değerlerle)
        let mockAddress2 = Address(street: "Kısa Sok. No:5", city: "Testabad", postalCode: "12345")
        let mockAppointment2 = Appointment(
            id: "prevAppt2",
            customerId: "custPrev2",
            plumberId: "plumPrev2",
            customerName: "Zeynep Çınar",
            plumberName: "Mehmet Demir",
            customerProfileImageUrl: nil,
            serviceType: "Su Kaçağı Tespiti",
            problemDescription: "Sadece kısa bir sorun, alt kata su sızıyor.", // Farklı problemDescription
            address: mockAddress2, // Farklı address
            requestedDateTime: Timestamp(date: Date().addingTimeInterval(86400 * 3)), // 3 gün sonrası
            status: .pending,
            createdAt: Timestamp(date: Date())
        )
        
        return List {
            PendingAppointmentRow(appointment: mockAppointment1)
            PendingAppointmentRow(appointment: mockAppointment2) // İkinci mock objeyi kullan
        }
        .listStyle(PlainListStyle())
    }
}
