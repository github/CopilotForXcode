import Status
import XCTest

@testable import GitHubCopilotService

final class CopilotAccessQuotaTests: XCTestCase {
    private func makeQuotaInfo(
        copilotPlan: String,
        unlimited: Bool = false,
        overagePermitted: Bool = true,
        tokenBasedBillingEnabled: Bool? = true,
        canUpgradePlan: Bool? = nil
    ) -> GitHubCopilotQuotaInfo {
        GitHubCopilotQuotaInfo(
            chat: QuotaSnapshot(unlimited: true, overagePermitted: false),
            completions: QuotaSnapshot(unlimited: true, overagePermitted: false),
            premiumInteractions: QuotaSnapshot(
                percentRemaining: 50,
                unlimited: unlimited,
                overagePermitted: overagePermitted,
                entitlement: 0,
                quotaRemaining: 0
            ),
            resetDate: "2026-12-01",
            resetDateUtc: "2026-12-01T00:00:00Z",
            copilotPlan: copilotPlan,
            tokenBasedBillingEnabled: tokenBasedBillingEnabled,
            canUpgradePlan: canUpgradePlan
        )
    }

    func test_organizationPlansIncludeCopilotAccess() {
        for plan in ["business", "enterprise", GitHubCopilotQuotaInfo.accessPlan] {
            XCTAssertTrue(GitHubCopilotQuotaInfo.isOrgPlan(plan), "Expected org plan: \(plan)")
            let info = makeQuotaInfo(copilotPlan: plan)
            XCTAssertTrue(info.isOrgPlan, "Expected info.isOrgPlan for \(plan)")
            XCTAssertTrue(info.isCBCE, "Expected info.isCBCE compatibility for \(plan)")
            XCTAssertFalse(info.isPaidIndividual, "Expected !isPaidIndividual for \(plan)")
            XCTAssertFalse(info.isFreeUser, "Expected !isFreeUser for \(plan)")
        }
    }

    func test_individualAndUnknownPlansAreNotOrganizationPlans() {
        let nonOrgPlans: [String?] = [
            nil,
            "",
            "free",
            "individual",
            "individual_pro",
            "individual_max",
            "unknown-plan",
        ]
        for plan in nonOrgPlans {
            XCTAssertFalse(GitHubCopilotQuotaInfo.isOrgPlan(plan), "Expected non-org plan: \(String(describing: plan))")
        }
    }

    func test_copilotAccessDisplayNameAndUnlimitedState() {
        let limited = makeQuotaInfo(copilotPlan: GitHubCopilotQuotaInfo.accessPlan, unlimited: false)
        XCTAssertEqual(limited.planDisplayName, "Copilot Access")
        XCTAssertTrue(limited.isAccessUser)
        XCTAssertFalse(limited.isOrgPlanUnlimited)

        let unlimited = makeQuotaInfo(copilotPlan: GitHubCopilotQuotaInfo.accessPlan, unlimited: true)
        XCTAssertEqual(unlimited.planDisplayName, "Copilot Access")
        XCTAssertTrue(unlimited.isOrgPlanUnlimited)
        XCTAssertTrue(unlimited.isCBCEUnlimited)
    }

    func test_organizationPlansNeverAllowUpgrade() {
        for plan in ["business", "enterprise", GitHubCopilotQuotaInfo.accessPlan] {
            for canUpgrade in [nil, true, false] as [Bool?] {
                let info = makeQuotaInfo(copilotPlan: plan, canUpgradePlan: canUpgrade)
                XCTAssertFalse(
                    info.isUpgradePlanAllowed,
                    "Org plan \(plan) should not allow upgrade (canUpgradePlan=\(String(describing: canUpgrade)))"
                )
            }
        }
    }

    func test_warningActionsEmptyForOrganizationPlansIncludingAccess() {
        let notifier = QuotaNotifierImpl.shared
        for plan in ["business", "enterprise", GitHubCopilotQuotaInfo.accessPlan] {
            for canUpgrade in [nil, true, false] as [Bool?] {
                let params = QuotaWarningParams(
                    title: "Usage Warning",
                    message: "Approaching limit",
                    severity: "warning",
                    copilotPlan: plan,
                    canUpgradePlan: canUpgrade
                )
                XCTAssertEqual(
                    notifier.buildWarningActions(params: params, quotaInfo: nil),
                    [],
                    "Expected no warning actions for \(plan) without cached quotaInfo"
                )

                let info = makeQuotaInfo(copilotPlan: plan, canUpgradePlan: canUpgrade)
                let paramsWithoutPlan = QuotaWarningParams(
                    title: "Usage Warning",
                    message: "Approaching limit",
                    severity: "warning",
                    copilotPlan: nil,
                    canUpgradePlan: canUpgrade
                )
                XCTAssertEqual(
                    notifier.buildWarningActions(params: paramsWithoutPlan, quotaInfo: info),
                    [],
                    "Expected no warning actions for \(plan) from cached quotaInfo"
                )
            }
        }
    }

    func test_warningActionsPreservedForIndividualPlans() {
        let notifier = QuotaNotifierImpl.shared
        let info = makeQuotaInfo(
            copilotPlan: "individual",
            overagePermitted: false,
            tokenBasedBillingEnabled: true,
            canUpgradePlan: true
        )
        let params = QuotaWarningParams(
            title: "Usage Warning",
            message: "Approaching limit",
            severity: "warning",
            copilotPlan: "individual",
            canUpgradePlan: true
        )

        let actions = notifier.buildWarningActions(params: params, quotaInfo: info)
        XCTAssertEqual(actions.map(\.title), ["Enable additional usage", "Upgrade plan"])
    }
}
