//
//  CreateAppointmentView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 4.06.2025.
//

import SwiftUI

struct CreateAppointmentView: View {
    @StateObject private var viewModel: CreateAppointmentViewModel
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var sessionManager: SessionManager // Adres gibi müşteri bilgilerine erişim için

    // Bu init, PlumberDetailView'daki .sheet'ten çağrılacak.
    init(plumber: User, customer: User) {
        _viewModel = StateObject(wrappedValue: CreateAppointmentViewModel(plumber: plumber, customer: customer))
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Tesisatçı Bilgileri")) {
                    HStack {
                        Text("Usta:")
                        Spacer()
                        Text(viewModel.plumber.fullName)
                    }
                    // İleride buraya tesisatçının uzmanlık alanı da eklenebilir.
                }

                Section(header: Text("Randevu Detayları")) {
                    DatePicker(
                        "Tarih ve Saat Seçin",
                        selection: $viewModel.selectedDate,
                        in: Date()..., // Sadece bugünden itibaren ve sonrası seçilebilir
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.graphical) // Veya .compact, .wheel
                    
                   
                }
                
                Section(header: Text("Adres Bilgileri")) {
                    TextField("Sokak / Cadde", text: Binding(
                        get: { viewModel.address.street ?? "" },
                        set: { viewModel.address.street = $0 }
                    ))
                    TextField("Şehir", text: Binding(
                        get: { viewModel.address.city ?? "" },
                        set: { viewModel.address.city = $0 }
                    ))
                    TextField("Posta Kodu (Opsiyonel)", text: Binding(
                        get: { viewModel.address.postalCode ?? "" },
                        set: { viewModel.address.postalCode = $0 }
                    ))
                    // TODO: Ülke, enlem/boylam (harita entegrasyonu ile) eklenebilir.
                }

                Section(header: Text("Sorun Açıklaması")) {
                    TextEditor(text: $viewModel.problemDescription)
                        .frame(height: 150) // Yüksekliği ayarla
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
            .navigationTitle("Randevu Talep Et")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.createAppointmentRequest()
                    }) {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Text("Talep Gönder")
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .onReceive(viewModel.$appointmentCreatedSuccessfully) { successful in
                if successful {
                    // Başarılı ise sheet'i kapat ve belki bir onay mesajı göster
                    presentationMode.wrappedValue.dismiss()
                    // TODO: Kullanıcıya bir "Randevu talebiniz alındı" mesajı gösterilebilir (Alert vs.)
                }
            }
        }
    }
}

// MARK: - Preview
struct CreateAppointmentView_Previews: PreviewProvider {
    static var previews: some View {
        // Mock User objeleri oluştur
        let mockPlumber = User(uid: "plumber1", email: "plumber@example.com", fullName: "Deneme Tesisatçı", userType: .plumber, expertise: ["water"])
        let mockCustomer = User(uid: "customer1", email: "customer@example.com", fullName: "Deneme Müşteri", userType: .customer,
                                defaultAddress: Address(street: "123 Ana Cadde", city: "Örnekşehir", postalCode: "34000", country: "Türkiye"))

        
        return CreateAppointmentView(plumber: mockPlumber, customer: mockCustomer)
            // .environmentObject(SessionManager()) // Eğer View içinde @EnvironmentObject SessionManager varsa
    }
}
