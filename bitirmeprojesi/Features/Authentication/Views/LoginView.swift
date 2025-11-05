// LoginView.swift
// bitirmeprojesi
// Created by Enes Turan on 31.05.2025.

import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @State private var showingRegisterSheet = false
    @State private var navigateToMainApp = false
    @FocusState private var focusedField: Field? // yeni eklendi

    enum Field {
        case email, password
    } // yeni eklendi

    let primaryButtonColor = Color.blue
    let secondaryButtonColor = Color.green
    let defaultCornerRadius: CGFloat = 12.0 // daha modern görünümlü

    var body: some View {
        NavigationView {
            ZStack {
                Image("BackgroundPattern") // yeni eklendi
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .opacity(0.13)

                ScrollView {
                    VStack(spacing: 25) {
                        Spacer(minLength: 20)

                        // Logo
                        Image("LaunchScreenLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 125, height: 125)
                            .padding(.bottom, 5)


                        Text("Giriş Yapın")
                            .font(.title2)
                            .foregroundColor(.black)

                        // Form Alanları
                        VStack(spacing: 16) {
                            HStack {
                                Image(systemName: "envelope")
                                    .foregroundColor(.gray)
                                TextField("E-posta Adresi", text: $viewModel.email)
                                    .focused($focusedField, equals: .email)
                                    .keyboardType(.emailAddress)
                                    .autocapitalization(.none)
                                    .textContentType(.emailAddress)
                            }
                            .padding()
                            .background(Color.white.opacity(0.9)) // renk iyileştirildi
                            .cornerRadius(defaultCornerRadius)
                            .frame(maxWidth: 360)
                            
                            HStack {
                                Image(systemName: "lock")
                                    .foregroundColor(.gray)
                                SecureField("Şifre", text: $viewModel.password)
                                    .focused($focusedField, equals: .password)
                                    .textContentType(.password)
                            }
                            .padding()
                            .background(Color.white.opacity(0.9)) // renk iyileştirildi
                            .cornerRadius(defaultCornerRadius)
                            .frame(maxWidth: 360) // yeni eklendi
                        }

                        // Hata Mesajı
                        if let errorMessage = viewModel.errorMessage {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.footnote)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }

                        // Giriş Yap Butonu
                        Button(action: {
                            viewModel.loginUser()
                        }) {
                            HStack {
                                Spacer()
                                if viewModel.isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("GİRİŞ YAP").fontWeight(.bold)
                                }
                                Spacer()
                            }
                            .padding()
                            .frame(height: 50)
                            .background(viewModel.isLoading ? Color.gray : secondaryButtonColor)
                            .foregroundColor(.white)
                            .cornerRadius(defaultCornerRadius)
                        }
                        .disabled(viewModel.isLoading)
                        .frame(maxWidth: 360) // yeni eklendi

                        // Şifreyi Unuttum
                        Button("Şifremi Unuttum?") {
                            viewModel.triggerPasswordResetAlert()
                        }
                        .font(.footnote)
                        .foregroundColor(primaryButtonColor)
                        .padding(.top, 5)

                        Spacer(minLength: 10)

                        // Kayıt Butonu
                        Button(action: {
                            showingRegisterSheet = true
                        }) {
                            HStack {
                                Text("Hesabınız yok mu?")
                                    .foregroundColor(.gray)
                                Text("Kayıt Olun")
                                    .fontWeight(.bold)
                                    .foregroundColor(primaryButtonColor)
                            }
                        }
                        .padding(.bottom, 40)

                    }
                    .padding(.horizontal, 30)
                    .frame(maxWidth: .infinity)
                }
                .sheet(isPresented: $showingRegisterSheet) {
                    RegisterView()
                }
                .alert(viewModel.passwordResetAlertTitle,
                       isPresented: $viewModel.showingPasswordResetAlert,
                       actions: {
                    if !viewModel.isSendingPasswordResetEmail {
                        TextField("Kayıtlı E-posta Adresiniz", text: $viewModel.passwordResetEmailInput)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)

                        Button("Sıfırlama Linki Gönder") {
                            viewModel.sendPasswordResetEmailAction()
                        }
                    }
                    Button(viewModel.isSendingPasswordResetEmail ? "Gönderiliyor..." : "Tamam", role: .cancel) {}
                        .disabled(viewModel.isSendingPasswordResetEmail)
                }, message: {
                    Text(viewModel.passwordResetAlertMessage)
                })
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
    }
}

struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        LoginView()
            .environmentObject(SessionManager())
    }
}
