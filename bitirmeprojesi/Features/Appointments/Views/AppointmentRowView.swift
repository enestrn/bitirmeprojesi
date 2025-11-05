//
//  AppointmentRowView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

import SwiftUI
import FirebaseFirestore
struct AppointmentRowView: View {
    let appointment: Appointment
    @EnvironmentObject var sessionManager: SessionManager // Mevcut kullanıcının kim olduğunu bilmek için

    // Karşı tarafın bilgilerini almak için computed properties
    private var counterPartyName: String {
        guard let currentUser = sessionManager.currentUser else { return "Bilinmeyen" }
        return currentUser.userType == .customer ? appointment.plumberName : appointment.customerName
    }

    private var counterPartyProfileImageUrl: String? {
        guard let currentUser = sessionManager.currentUser else { return nil }
        return currentUser.userType == .customer ? appointment.plumberProfileImageUrl : appointment.customerProfileImageUrl
    }
    
    // Duruma göre renk belirleme
    private var statusColor: Color {
        switch appointment.status {
        case .pending: return .orange
        case .confirmed: return .blue
        case .completed: return .green
        case .cancelledByCustomer, .cancelledByPlumber: return .red
        default: return .gray // Diğer durumlar için (rescheduled vs.)
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            // --- KARŞI TARAF PROFİL RESMİ (AsyncImage ile) ---
            Group {
                if let imageUrlString = counterPartyProfileImageUrl, let url = URL(string: imageUrlString) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ProgressView()
                                .frame(width: 50, height: 50)
                                .background(Color.gray.opacity(0.1))
                                .clipShape(Circle())
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: .fill)
                                .frame(width: 50, height: 50)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.gray.opacity(0.1), lineWidth: 0.5))
                        case .failure:
                            defaultProfileImageView
                        @unknown default:
                            EmptyView()
                        }
                    }
                } else {
                    defaultProfileImageView
                }
            }
            
            VStack(alignment: .leading, spacing: 5) {
                Text(counterPartyName)
                    .font(.headline)
                    .fontWeight(.semibold)

                Text("Tarih: \(appointment.requestedDateTime.dateValue(), formatter: itemDateTimeFormatter)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                // --- YENİ: Durum etiketi görünümü ---
                Text(appointment.status.displayName)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.1))
                    .foregroundColor(statusColor)
                    .cornerRadius(8)
            }

            Spacer()

            
        }
        .padding(12)
        // --- YENİ: Kart görünümü için arka plan ---
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
    }

    private var defaultProfileImageView: some View {
        Image(systemName: "person.circle.fill")
            .resizable().scaledToFit().frame(width: 50, height: 50)
            .foregroundColor(.gray.opacity(0.5)).clipShape(Circle())
    }
}

// Tarih ve saat formatlamak için yardımcı bir DateFormatter
private let itemDateTimeFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "dd MMM yyyy, HH:mm" // Örn: 01 Haz 2024, 14:30
    formatter.locale = Locale(identifier: "tr_TR")
    return formatter
}()

// MARK: - Preview
struct AppointmentRowView_Previews: PreviewProvider {
    static var previews: some View {
        // Mock SessionManager ve Kullanıcılar
        let mockSessionManagerCustomer = SessionManager()
        let customer = User(uid: "cust1", email: "c@e.com", fullName: "Müşteri Ali", userType: .customer)
        mockSessionManagerCustomer.currentUser = customer
        
        let mockSessionManagerPlumber = SessionManager()
        let plumber = User(uid: "plum1", email: "p@e.com", fullName: "Tesisatçı Veli", userType: .plumber)
        mockSessionManagerPlumber.currentUser = plumber

        // Mock Randevular
        let mockAddress = Address(street: "123 Test Sok.", city: "Örnekşehir")
        let pendingAppointment = Appointment(customerId: "cust1", plumberId: "plum1", customerName: "Müşteri Ali", plumberName: "Tesisatçı Veli", problemDescription: "Musluk damlatıyor", address: mockAddress, requestedDateTime: Timestamp(date: Date().addingTimeInterval(172800)), status: .pending)
        let confirmedAppointment = Appointment(customerId: "cust1", plumberId: "plum1", customerName: "Müşteri Ali", plumberName: "Tesisatçı Veli", problemDescription: "Kombi arızası", address: mockAddress, requestedDateTime: Timestamp(date: Date().addingTimeInterval(259200)), confirmedDateTime: Timestamp(date: Date().addingTimeInterval(260000)), status: .confirmed)

        return List {
            Section("Müşteri Olarak Görünüm") {
                AppointmentRowView(appointment: pendingAppointment)
                    .environmentObject(mockSessionManagerCustomer)
                AppointmentRowView(appointment: confirmedAppointment)
                    .environmentObject(mockSessionManagerCustomer)
            }
            Section("Tesisatçı Olarak Görünüm") {
                AppointmentRowView(appointment: pendingAppointment)
                    .environmentObject(mockSessionManagerPlumber)
                AppointmentRowView(appointment: confirmedAppointment)
                    .environmentObject(mockSessionManagerPlumber)
            }
        }
        .listStyle(InsetGroupedListStyle())
    }
}
