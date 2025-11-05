import SwiftUI

struct CitySelectionView: View {
    // Bu View, CitySelectionViewModel'i kullanacak.
    @StateObject private var viewModel: CitySelectionViewModel
    
    // Bu init, CustomerHomeView'daki NavigationLink'ten çağrılacak
    // ve sadece selectedExpertise parametresini alacak.
    init(selectedExpertise: Expertise) {
        // CitySelectionViewModel'i initialize ediyoruz.
        _viewModel = StateObject(wrappedValue: CitySelectionViewModel(selectedExpertise: selectedExpertise))
    }

    var body: some View {
        ZStack { // 1. Ana ZStack eklendi
            Image("BackgroundPattern") // 2. Arka plan görseli
                .resizable()
                .scaledToFill()
                .opacity(0.13)
                .ignoresSafeArea()

            Group { // Koşullu View'lar için Group
                if viewModel.isLoading {
                    VStack { // Yükleme durumu için
                        Spacer()
                        ProgressView()
                        Text("Bölgeler Yükleniyor...")
                            .padding(.top)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity) // ZStack içinde tüm alanı kaplaması için
                    // .background(.clear) // Zaten Group ve ZStack sayesinde arka plan görünür
                } else if let errorMessage = viewModel.errorMessage {
                    VStack { // Hata durumu için
                        Spacer()
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.largeTitle).foregroundColor(.red).padding(.bottom)
                        Text(errorMessage)
                            .foregroundColor(.red).multilineTextAlignment(.center).padding(.horizontal)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // .background(.clear)
                } else if viewModel.availableServiceRegions.isEmpty {
                    VStack { // Boş liste durumu için
                        Spacer()
                        Image(systemName: "mappin.and.ellipse")
                            .font(.largeTitle).foregroundColor(.gray).padding(.bottom)
                        Text("Bu uzmanlık alanında hizmet veren aktif bir bölge bulunamadı.")
                            .foregroundColor(.gray).multilineTextAlignment(.center).padding(.horizontal)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // .background(.clear)
                } else {
                    // Veri varsa List'i göster
                    List {
                        // "Tüm Bölgeler" seçeneği
                        NavigationLink(
                            destination: FilteredPlumbersView( // Burası doğru, FilteredPlumbersView'a yönlendiriyor
                                selectedExpertise: viewModel.selectedExpertise,
                                selectedRegion: nil // "Tüm Bölgeler" için selectedRegion nil gönderilir
                            )
                        ) {
                            Text("Tüm Bölgeler")
                                .font(.headline)
                        }
                        
                        Section(header: Text("Bölgeler")) {
                            ForEach(viewModel.availableServiceRegions) { region in // ServiceRegion zaten Identifiable
                                NavigationLink(
                                    destination: FilteredPlumbersView( // Burası da doğru
                                        selectedExpertise: viewModel.selectedExpertise,
                                        selectedRegion: region // Seçilen region objesini gönder
                                    )
                                ) {
                                    Text(region.displayName) // region'ın displayName'ini göster
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden) // 3. List'in arka planını gizle
                }
            }
        }
        .navigationTitle(viewModel.selectedExpertise.displayName)
        
    }
}



struct CitySelectionView_Previews: PreviewProvider {
    static var previews: some View {
        

        NavigationView { // Preview'da NavigationLink'lerin çalışması için
            // CitySelectionView'ın init'i sadece selectedExpertise bekliyor.
            CitySelectionView(selectedExpertise: .water)
        }
        .previewDisplayName("Su İçin Bölge Seçimi")

        NavigationView {
            CitySelectionView(selectedExpertise: .gas) 
        }
        .previewDisplayName("Gaz İçin Bölge Seçimi")
        
        
    }
}
