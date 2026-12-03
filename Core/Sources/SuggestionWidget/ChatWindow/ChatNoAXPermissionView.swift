import SwiftUI
import Perception
import SharedUIComponents
import Toast

struct ChatNoAXPermissionView: View {
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        WithPerceptionTracking {
            VStack(spacing: 0) {
                VStack(alignment: .center, spacing: 20) {
                    Spacer()
                    Image("CopilotError")
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFill()
                        .scaledFrame(width: 64.0, height: 64.0)
                        .foregroundColor(.primary)
                    
                    Text("Accessibility Permission Required")
                        .scaledFont(.largeTitle)
                        .multilineTextAlignment(.center)
                    
                    Text("Please grant accessibility permission for GitHub Copilot to work with Xcode.\nClick below to open Permission Settings and reveal the extension in Finder, then drag it into the settings list.")
                        .scaledFont(.body)
                        .multilineTextAlignment(.center)
                    
                    VStack(spacing: 12) {
                        Button("Open Permission Settings") {
                            NSWorkspace.openAccessibilityPreferencesAndRevealExtension()
                        }
                        .scaledFont(.body)
                        .buttonStyle(.borderedProminent)

                        Button("View How-to Guide") {
                            openURL(NSWorkspace.accessibilityTroubleshootingURL)
                        }
                        .scaledFont(.body)
                        .buttonStyle(.borderless)
                        .foregroundColor(Color(nsColor: .linkColor))
                    }
                    
                    Spacer()
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
            }
            .xcodeStyleFrame()
            .ignoresSafeArea(edges: .top)
        }
    }
}

struct ChatNoAXPermission_Previews: PreviewProvider {
    static var previews: some View {
        ChatNoAXPermissionView()
    }
}
