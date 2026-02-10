import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var env: AppEnvironment
    @ObservedObject private var settings: SettingsStore

    @State private var apiKey = ""
    @State private var statusMessage: String?

    init(settings: SettingsStore) {
        self._settings = ObservedObject(wrappedValue: settings)
    }

    var body: some View {
        Form {
            Section(header: Text("LLM")) {
                TextField("Clé API", text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)

                Button("Enregistrer") { saveKey() }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section(header: Text("Open Food Facts")) {
                Toggle("Recherche OFF activée", isOn: $settings.enableOFFSearch)
                Toggle("Fallback v0 pour nutriments (et estimés)", isOn: $settings.enableV0Fallback)
                Toggle("Utiliser nutriments_estimated si manquant", isOn: $settings.useEstimatedNutrients)
            }
        }
        .navigationTitle("Réglages")
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
        .onAppear {
            apiKey = env.keychain.get(.llmApiKey) ?? ""
        }
    }

    private func saveKey() {
        do {
            try env.keychain.set(apiKey.isEmpty ? nil : apiKey, for: .llmApiKey)
            statusMessage = "Clé enregistrée."
        } catch {
            statusMessage = "Erreur de stockage."
        }
    }
}
