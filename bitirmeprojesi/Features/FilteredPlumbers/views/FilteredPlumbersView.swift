//
//  FilteredPlumbersView.swift
//  bitirmeprojesi
//
//  Created by Enes Turan on 31.05.2025.
//

import SwiftUI

struct FilteredPlumbersView: View {
    @StateObject private var viewModel: FilteredPlumbersViewModel
    @EnvironmentObject var sessionManager: SessionManager

    init(selectedExpertise: Expertise, selectedRegion: ServiceRegion?) {
        _viewModel = StateObject(wrappedValue: FilteredPlumbersViewModel(
            selectedExpertise: selectedExpertise,
            selectedRegion: selectedRegion
        ))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image("BackgroundPattern")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .opacity(0.13)

            VStack(spacing: 0) {
                SearchBar(searchText: $viewModel.searchText)
                    .padding(.horizontal, 16) // <-- burada 16-20 px gibi margin ver

                contentBasedOnState
            }
        }
        .navigationTitle(navigationBarTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var contentBasedOnState: some View {
        if viewModel.isLoading && viewModel.plumbers.isEmpty {
            VStack {
                Spacer()
                ProgressView("Tesisatçılar Yükleniyor...")
                Spacer()
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 15) {
                Spacer()
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40)).foregroundColor(.red)
                Text(errorMessage)
                    .foregroundColor(.red).multilineTextAlignment(.center).padding(.horizontal)
                Button("Tekrar Dene") {
                    viewModel.refreshPlumbersData()
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.plumbers.isEmpty {
            VStack(spacing: 15) {
                Spacer()
                Image(systemName: viewModel.searchText.isEmpty ? "person.3.sequence.fill" : "magnifyingglass")
                    .font(.system(size: 50)).foregroundColor(.gray.opacity(0.7))
                Text(viewModel.searchText.isEmpty ? "Bu kriterlere uygun tesisatçı bulunamadı." : "Aramanızla eşleşen tesisatçı bulunamadı.")
                    .font(.headline).foregroundColor(.gray)
                    .multilineTextAlignment(.center).padding(.horizontal)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(viewModel.plumbers) { plumber in
                    NavigationLink(
                        destination: PlumberDetailView(plumber: plumber)
                            .environmentObject(sessionManager)
                    ) {
                        PlumberCardView(plumber: plumber)
                            .frame(maxWidth: .infinity) // bu olsun
                                .padding(.vertical, 4)
                                .padding(.horizontal, 8) // Kenarlardan kurtar
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                    .listRowBackground(Color.clear)
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .listStyle(PlainListStyle())
            .padding(.horizontal, 16) // <-- bu da kartların sola yapışmasını engeller
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .refreshable {
                viewModel.refreshPlumbersData()
            }
        }
    }

    private var navigationBarTitle: String {
        if let region = viewModel.selectedRegion {
            return "\(viewModel.selectedExpertise.displayName) - \(region.displayName)"
        } else {
            return viewModel.selectedExpertise.displayName
        }
    }
}

struct SearchBar: View {
    @Binding var searchText: String
    @FocusState private var isSearchBarFocused: Bool

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)

            TextField("Tesisatçı adı veya firma ara...", text: $searchText)
                .textFieldStyle(.plain)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .focused($isSearchBarFocused)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    isSearchBarFocused = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray.opacity(0.6))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white)
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 2)
    }
}

// MARK: - Preview
struct FilteredPlumbersView_Previews: PreviewProvider {
    static var previews: some View {
        let mockSessionManager = SessionManager()
        mockSessionManager.currentUser = User(uid: "previewCust", email: "c@p.com", fullName: "Preview Müşteri", userType: .customer)
        mockSessionManager.isLoadingAuthState = false

        return Group {
            NavigationView {
                FilteredPlumbersView(selectedExpertise: .gas, selectedRegion: .ankara)
            }
            .environmentObject(mockSessionManager)
            .previewDisplayName("Doğalgaz - Ankara")

            NavigationView {
                FilteredPlumbersView(selectedExpertise: .water, selectedRegion: nil)
            }
            .environmentObject(mockSessionManager)
            .previewDisplayName("Su - Tüm Bölgeler")
        }
    }
}
