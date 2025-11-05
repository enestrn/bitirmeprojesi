//
//  SimulatedPaymentView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 7.06.2025.
//

// Features/Appointments/Views/SimulatedPaymentView.swift
import SwiftUI
import FirebaseCore
import FirebaseFirestore

struct SimulatedPaymentView: View {

    @StateObject private var viewModel: SimulatedPaymentViewModel
    @Environment(\.presentationMode) var presentationMode

    init(appointment: Appointment) {
        _viewModel = StateObject(wrappedValue: SimulatedPaymentViewModel(appointment: appointment))
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Ödeme Bilgileri")) {
                    HStack {
                        Text("Ödenecek Tutar:")
                        Spacer()
                        Text(String(format: "%.2f %@",
                                    viewModel.appointment.estimatedPrice ?? 0.0,
                                    viewModel.appointment.priceCurrency ?? "TRY"))
                            .fontWeight(.bold)
                    }
                }

                Section(header: Text("Kart Bilgileri (Simülasyon)")) {
                    TextField("Kart Numarası (örn: 1234567812345678)", text: $viewModel.cardNumber)
                        .keyboardType(.numberPad)
                    TextField("Son Kullanma Tarihi (AYYIL)", text: $viewModel.expiryDate)
                        .keyboardType(.numberPad)
                    TextField("CVV (örn: 123)", text: $viewModel.cvv)
                        .keyboardType(.numberPad)
                }
                
                Section {
                    Toggle("İşin başarıyla tamamlandığını ve belirtilen tutarı ödemeyi onaylıyorum.", isOn: $viewModel.jobCompletionConfirmed)
                        .font(.footnote) // Biraz daha küçük
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Ödeme Yap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.processSimulatedPayment()
                    }) {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Text("Ödeme Yap")
                        }
                    }
                    .disabled(viewModel.isLoading || !viewModel.jobCompletionConfirmed) // İş onaylanmadan ve yüklenmiyorsa aktif
                }
            }
            .onReceive(viewModel.$paymentSuccessful) { successful in
                if successful {
                    presentationMode.wrappedValue.dismiss()

                }
            }
        }
    }
}

// MARK: - Preview
struct SimulatedPaymentView_Previews: PreviewProvider {
    static var previews: some View {
        let mockAppointment = Appointment(
            customerId: "cust1", plumberId: "plum1",
            customerName: "Müşteri Ali", plumberName: "Tesisatçı Veli",
            problemDescription: "Musluk", address: Address(city: "İstanbul"),
            requestedDateTime: Timestamp(), status: .completed, // Tesisatçı tamamladı varsayalım
            estimatedPrice: 350.0, priceCurrency: "TRY"
        )
        
        return SimulatedPaymentView(appointment: mockAppointment)
    }
}
