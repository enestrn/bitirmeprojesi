// RegisterView.swift
import SwiftUI

struct RegisterView: View {
    @StateObject private var viewModel = RegisterViewModel()
    @Environment(\.presentationMode) var presentationMode

    @FocusState private var focusedField: Field?

    enum Field {
        case fullName, email, password, confirmPassword, bio
    }

    var body: some View {
        NavigationView {
            ZStack {
                Image("BackgroundPattern")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .opacity(0.13)

                ScrollView {
                    VStack(alignment: .center, spacing: 20) {

                        Text("Yeni Hesap Oluştur")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .padding(.bottom)

                        Group {
                            HStack {
                                Image(systemName: "person")
                                    .foregroundColor(.gray)
                                TextField("Ad Soyad", text: $viewModel.fullName)
                                    .focused($focusedField, equals: .fullName)
                                    .textContentType(.name)
                            }
                            .padding()
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(10)
                            .frame(maxWidth: 360)

                            HStack {
                                Image(systemName: "envelope")
                                    .foregroundColor(.gray)
                                TextField("E-posta Adresi", text: $viewModel.email)
                                    .keyboardType(.emailAddress)
                                    .autocapitalization(.none)
                                    .textContentType(.emailAddress)
                                    .focused($focusedField, equals: .email)
                            }
                            .padding()
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(10)
                            .frame(maxWidth: 360)

                            HStack {
                                Image(systemName: "lock")
                                    .foregroundColor(.gray)
                                SecureField("Şifre", text: $viewModel.password)
                                    .textContentType(.newPassword)
                                    .focused($focusedField, equals: .password)
                            }
                            .padding()
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(10)
                            .frame(maxWidth: 360)

                            HStack {
                                Image(systemName: "lock")
                                    .foregroundColor(.gray)
                                SecureField("Şifre Tekrar", text: $viewModel.confirmPassword)
                                    .textContentType(.newPassword)
                                    .focused($focusedField, equals: .confirmPassword)
                            }
                            .padding()
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(10)
                            .frame(maxWidth: 360)
                        }

                        Picker("Hesap Türü", selection: $viewModel.userType) {
                            ForEach(viewModel.allUserTypes) { type in
                                Text(type.displayName).tag(type)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .frame(maxWidth: 360) // taşma engellendi
                        .padding(.vertical)

                        if viewModel.userType == .plumber {
                            plumberSpecificFieldsSection
                        }

                        if let errorMessage = viewModel.errorMessage {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.top, 5)
                        }

                        Button(action: {
                            viewModel.registerUser()
                        }) {
                            HStack {
                                Spacer()
                                if viewModel.isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("Kayıt Ol").fontWeight(.semibold)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(viewModel.isLoading ? Color.gray : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                            .frame(maxWidth: 360)
                        }
                        .disabled(viewModel.isLoading)
                    }
                    .padding(.horizontal)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Yeni Hesap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .onReceive(viewModel.$registrationSuccessful) { successful in
                if successful {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var plumberSpecificFieldsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Tesisatçı Bilgileri")
                .font(.title3)
                .fontWeight(.semibold)

            TextField("Firma Adı (Opsiyonel)", text: $viewModel.companyName)
                .padding()
                .background(Color.white.opacity(0.9))
                .cornerRadius(10)
                .frame(maxWidth: 360)

            VStack(alignment: .leading) {
                Text("Uzmanlık Alanları").font(.headline)
                ForEach(viewModel.allExpertiseOptions) { expertise in
                    Button(action: {
                        viewModel.toggleExpertiseSelection(expertise)
                    }) {
                        HStack {
                            Text(expertise.displayName)
                            Spacer()
                            Image(systemName: viewModel.selectedExpertise.contains(expertise) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(viewModel.selectedExpertise.contains(expertise) ? .blue : .gray)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .frame(maxWidth: 360)
                }
            }

            VStack(alignment: .leading) {
                Text("Hizmet Verdiğiniz Bölgeler").font(.headline)
                ForEach(viewModel.allServiceRegionOptions) { region in
                    Button(action: {
                        viewModel.toggleServiceRegionSelection(region)
                    }) {
                        HStack {
                            Text(region.displayName)
                            Spacer()
                            Image(systemName: viewModel.selectedServiceRegions.contains(region) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(viewModel.selectedServiceRegions.contains(region) ? .blue : .gray)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .frame(maxWidth: 360)
                }
            }

            TextField("Hakkınızda Kısa Bilgi (Opsiyonel)", text: $viewModel.bio, axis: .vertical)
                .padding()
                .background(Color.white.opacity(0.9))
                .cornerRadius(10)
                .frame(minHeight: 80)
                .frame(maxWidth: 360)
        }
    }
}

struct RegisterView_Previews: PreviewProvider {
    static var previews: some View {
        RegisterView()
    }
}
