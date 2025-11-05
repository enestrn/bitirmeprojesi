// SplashScreenView.swift
import SwiftUI

struct SplashScreenView: View {
    @Binding var isActive: Bool // Bu, App struct'ından gelecek

    @State private var logoSize = 0.8
    @State private var logoOpacity = 0.5
    @State private var poweredByOpacity = 0.0 // Başlangıçta görünmez

    var body: some View {
        ZStack {
            // Arka plan her zaman beyaz olacak
            Color.white
                .ignoresSafeArea()

            VStack {
                Spacer() // Logoyu ve başlığı biraz aşağı iter

                VStack(spacing: 20) { // Logo ve başlık arasına boşluk
                    Image("LaunchScreenLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 180, height: 180)

                }
                .scaleEffect(logoSize)
                .opacity(logoOpacity)
                .onAppear {
                    // Logo ve başlık için animasyon
                    withAnimation(.easeIn(duration: 1.2)) {
                        self.logoSize = 1.0 // Tam boyutuna gelsin
                        self.logoOpacity = 1.0 // Tamamen görünsün
                    }
                }

                Spacer() // "Powered by" yazısını en alta iter

                Text("Powered by A. Enes Turan")
                    .font(.system(size: 16, weight: .medium)) // Yazı boyutu büyütüldü ve kalınlığı ayarlandı
                    .foregroundColor(Color.blue) // Yazı rengi mavi
                    .opacity(poweredByOpacity)
                    .padding(.bottom, 30) // Alttan boşluk
                    .onAppear {
                        // "Powered by" yazısı için gecikmeli animasyon
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation(.easeIn(duration: 0.8)) {
                                self.poweredByOpacity = 1.0
                            }
                        }
                    }
            }
        }
        .onAppear {
            // 3 saniye sonra isActive'i true yaparak ContentView'a geçişi tetikle
            // Bu zamanlayıcı, animasyonlarla birlikte çalışacak.
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        self.isActive = true
                }
            }
        }
    }
}

struct SplashScreenView_Previews: PreviewProvider {
    static var previews: some View {
        SplashScreenView(isActive: .constant(false))
    }
}
