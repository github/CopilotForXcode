import ConversationServiceProvider
import Foundation
import LanguageServerProtocol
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

    func test_createConversationAndTurnUseModelInfoInsteadOfDeprecatedModelFields() async throws {
        final class CapturingServer: GitHubCopilotLSP {
            var capturedCreateParams: ConversationCreateParams?
            var capturedTurnParams: TurnCreateParams?

            func sendNotification(_: LanguageServerProtocol.ClientNotification) async throws {}

            func sendRequest<E>(_ endpoint: E) async throws -> E.Response where E: GitHubCopilotRequestType {
                if let create = endpoint as? GitHubCopilotRequest.CreateConversation {
                    capturedCreateParams = create.params
                } else if let turn = endpoint as? GitHubCopilotRequest.CreateTurn {
                    capturedTurnParams = turn.params
                }
                let json = #"{"conversationId":"conv-1","turnId":"turn-1"}"#
                return try JSONDecoder().decode(E.Response.self, from: Data(json.utf8))
            }

            func sendRequest<E>(_ endpoint: E, timeout: TimeInterval) async throws -> E.Response where E: GitHubCopilotRequestType {
                try await sendRequest(endpoint)
            }

            var eventSequence: ServerConnection.EventSequence {
                let result = ServerConnection.EventSequence.makeStream()
                result.continuation.finish()
                return result.stream
            }
        }

        let server = CapturingServer()
        let service = GitHubCopilotService(designatedServer: server)

        _ = try await service.createConversation(
            .string("hello"),
            workDoneToken: "wdt-1",
            workspaceFolder: "file:///tmp",
            activeDoc: nil,
            skills: [],
            ignoredSkills: nil,
            references: [],
            model: "mai-code-2",
            modelProviderName: nil,
            reasoningEffort: "low",
            turns: [],
            agentMode: true,
            customChatModeId: nil,
            userLanguage: nil
        )

        XCTAssertNil(server.capturedCreateParams?.model)
        XCTAssertNil(server.capturedCreateParams?.modelProviderName)
        XCTAssertEqual(server.capturedCreateParams?.modelInfo?.id, "mai-code-2")
        XCTAssertNil(server.capturedCreateParams?.modelInfo?.providerName)
        XCTAssertEqual(server.capturedCreateParams?.modelInfo?.reasoningEffort, "low")

        _ = try await service.createTurn(
            .string("follow up"),
            workDoneToken: "wdt-2",
            conversationId: "conv-1",
            turnId: nil,
            activeDoc: nil,
            ignoredSkills: nil,
            references: [],
            model: "claude-sonnet-4",
            modelProviderName: "Anthropic",
            reasoningEffort: nil,
            workspaceFolder: "file:///tmp",
            agentMode: true,
            customChatModeId: nil
        )

        XCTAssertNil(server.capturedTurnParams?.model)
        XCTAssertNil(server.capturedTurnParams?.modelProviderName)
        XCTAssertEqual(server.capturedTurnParams?.modelInfo?.id, "claude-sonnet-4")
        XCTAssertEqual(server.capturedTurnParams?.modelInfo?.providerName, "Anthropic")
        XCTAssertNil(server.capturedTurnParams?.modelInfo?.reasoningEffort)
    }
}
