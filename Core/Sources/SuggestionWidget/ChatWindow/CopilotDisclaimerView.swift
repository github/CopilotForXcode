import SharedUIComponents
import SwiftUI

struct CopilotDisclaimerView: View {
    static var content: AttributedString {
        var text = AttributedString(localized: "Copilot Free and Copilot Pro may show [public code](https://docs.github.com/en/copilot/how-tos/copilot-in-your-ide/copilot-for-common-tasks/find-matching-code) suggestions and collect telemetry. You can change these [GitHub settings](https://github.com/settings/copilot/features) at any time. By continuing, you agree to our [terms](https://github.com/customer-terms/github-copilot-product-specific-terms) and [privacy policy](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).")
        for run in text.runs where run.link != nil {
            text[run.range].underlineStyle = .single
        }
        return text
    }

    var body: some View {
        Text(Self.content)
            .scaledFont(.system(size: 12))
            .tint(Color(nsColor: .linkColor))
    }
}
