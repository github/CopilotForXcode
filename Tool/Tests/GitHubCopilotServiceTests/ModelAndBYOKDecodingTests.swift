import ConversationServiceProvider
import Foundation
import XCTest

@testable import GitHubCopilotService

final class ModelAndBYOKDecodingTests: XCTestCase {
    func test_decodeAutoModelWithDiscountOnlyBilling() throws {
        let json = """
        {
            "modelFamily": "auto",
            "modelName": "Auto",
            "id": "auto",
            "scopes": ["inline", "chat-panel", "agent-panel"],
            "preview": false,
            "isChatDefault": false,
            "isChatFallback": false,
            "capabilities": {
                "supports": {
                    "vision": true,
                    "supportsReasoningEffortLevel": false
                }
            },
            "billing": {
                "discountPercent": 10
            }
        }
        """

        let model = try JSONDecoder().decode(CopilotModel.self, from: Data(json.utf8))
        XCTAssertEqual(model.id, "auto")
        XCTAssertNil(model.billing?.isPremium)
        XCTAssertNil(model.billing?.multiplier)
        XCTAssertEqual(model.billing?.discountPercent, 10)
    }

    func test_decodeBYOKListApiKeysSkipsUnknownProviders() throws {
        let json = """
        {
            "apiKeys": [
                {
                    "providerName": "f72a3005-bf0a-480c-a0c1-db624e0eefb2",
                    "apiKey": "custom-secret"
                },
                {
                    "providerName": "OpenAI",
                    "apiKey": "sk-test"
                },
                {
                    "providerName": "Ollama",
                    "apiKey": "ollama-key"
                }
            ]
        }
        """

        let response = try JSONDecoder().decode(BYOKListApiKeysResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.apiKeys.count, 1)
        XCTAssertEqual(response.apiKeys.first?.providerName, .OpenAI)
        XCTAssertEqual(response.apiKeys.first?.apiKey, "sk-test")
    }

    func test_decodeBYOKListModelsSkipsUnknownProviders() throws {
        let json = """
        {
            "models": [
                {
                    "providerName": "f72a3005-bf0a-480c-a0c1-db624e0eefb2",
                    "modelId": "custom-model",
                    "isRegistered": true,
                    "isCustomModel": true
                },
                {
                    "providerName": "Anthropic",
                    "modelId": "claude-sonnet-4",
                    "isRegistered": true,
                    "isCustomModel": false
                }
            ]
        }
        """

        let response = try JSONDecoder().decode(BYOKListModelsResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.models.count, 1)
        XCTAssertEqual(response.models.first?.providerName, .Anthropic)
        XCTAssertEqual(response.models.first?.modelId, "claude-sonnet-4")
    }
}
