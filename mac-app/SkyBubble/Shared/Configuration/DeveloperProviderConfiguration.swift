import Foundation

struct DeveloperProviderConfiguration: Codable, Hashable, Sendable {
    var providerName: String
    var apiBaseURL: URL
    var credentialKeychainService: String
    var credentialKeychainAccount: String
    var licenceConfirmed: Bool

    init(
        providerName: String,
        apiBaseURL: URL,
        credentialKeychainService: String = AppConfiguration.developmentCredentialService,
        credentialKeychainAccount: String = AppConfiguration.developmentCredentialAccount,
        licenceConfirmed: Bool
    ) {
        self.providerName = providerName
        self.apiBaseURL = apiBaseURL
        self.credentialKeychainService = credentialKeychainService
        self.credentialKeychainAccount = credentialKeychainAccount
        self.licenceConfirmed = licenceConfirmed
    }
}

