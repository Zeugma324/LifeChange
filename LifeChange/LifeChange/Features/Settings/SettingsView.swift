import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var env: AppEnvironment
    @State private var apiKey = ""
    @State private var statusMessage: String?

    var body: some View {
        Form {
            Section(header: Text("LLM")) {
                TextField("Clé API", text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                Button("Enregistrer") {
                    saveKey()
                }
                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section(header: Text("Open Food Facts")) {
                Toggle("Recherche OFF activée", isOn: $env.settings.enableOFFSearch)
                Toggle("Fallback v0 pour nutriments_estimated", isOn: $env.settings.enableV0Fallback)
                Toggle("Utiliser nutriments_estimated si manquant", isOn: $env.settings.useEstimatedNutrients)
            }
        }
        .navigationTitle("Réglages")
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
