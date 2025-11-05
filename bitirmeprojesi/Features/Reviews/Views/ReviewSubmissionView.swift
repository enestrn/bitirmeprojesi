//
//  ReviewSubmissionView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

import SwiftUI
import FirebaseCore
import FirebaseFirestore

struct ReviewSubmissionView: View {
    @StateObject private var viewModel: ReviewSubmissionViewModel
    @Environment(\.presentationMode) var presentationMode

    // Bu init, AppointmentDetailView'dan çağrılacak
    init(appointment: Appointment, plumber: User, customer: User) {
        _viewModel = StateObject(wrappedValue: ReviewSubmissionViewModel(appointment: appointment,
                                                                       plumber: plumber,
                                                                       customer: customer))
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Tesisatçı: \(viewModel.plumber.fullName)")) {
                    Text("Lütfen aldığınız hizmeti değerlendirin.")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }

                Section(header: Text("Puanınız")) {
                    HStack(spacing: 10) {
                        Spacer() // Yıldızları ortalamak için
                        ForEach(1...5, id: \.self) { starNumber in
                            Image(systemName: starNumber <= viewModel.rating ? "star.fill" : "star")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 35, height: 35)
                                .foregroundColor(starNumber <= viewModel.rating ? .yellow : .gray.opacity(0.5))
                                .onTapGesture {
                                    viewModel.rating = starNumber
                                }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 10)
                }

                Section(header: Text("Yorumunuz (Opsiyonel)")) {
                    TextEditor(text: $viewModel.comment)
                        .frame(height: 150)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                }
                
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Değerlendirme Yap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.submitReview()
                    }) {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Text("Gönder")
                        }
                    }
                    .disabled(viewModel.isLoading || viewModel.rating == 0) // Puan verilmemişse butonu pasif yap
                }
            }
            .onReceive(viewModel.$reviewSubmittedSuccessfully) { successful in
                if successful {
                    
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
    }
}

// MARK: - Preview
struct ReviewSubmissionView_Previews: PreviewProvider {
    static var previews: some View {
        let mockAppointment = Appointment(
            id: "apptReview123", customerId: "cust1", plumberId: "plum1",
            customerName: "Preview Müşteri", plumberName: "Preview Tesisatçı",
            problemDescription: "Sorun çözüldü", address: Address(city: "Test Şehir"),
            requestedDateTime: Timestamp(), status: .completed
        )
        let mockPlumber = User(uid: "plum1", email: "p@e.com", fullName: "Preview Tesisatçı", userType: .plumber)
        let mockCustomer = User(uid: "cust1", email: "c@e.com", fullName: "Preview Müşteri", userType: .customer)
        
        return ReviewSubmissionView(appointment: mockAppointment, plumber: mockPlumber, customer: mockCustomer)
    }
}
extension Notification.Name {
    static let plumberRatingUpdated = Notification.Name("plumberRatingUpdated")
}
