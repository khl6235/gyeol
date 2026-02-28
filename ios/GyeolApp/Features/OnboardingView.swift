#if os(iOS)
import SwiftUI
import UIKit

struct OnboardingView: View {
    let onGrantTap: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Text("결")
                .font(.system(size: 44, weight: .bold, design: .serif))
                .foregroundStyle(GyeolTheme.textPrimary)

            Text("사진의 무드를 이어주다")
                .font(.headline)
                .foregroundStyle(GyeolTheme.textSecondary)

            Text("갤러리에서 기준 사진과 비슷한 감도의 사진을 추려드릴게요.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(GyeolTheme.textSecondary)
                .padding(.horizontal, 28)

            Spacer()

            Button(action: onGrantTap) {
                Text("사진 접근 허용")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GyeolTheme.accent)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Button("설정 열기") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                openURL(url)
            }
            .font(.footnote)
            .foregroundStyle(GyeolTheme.textSecondary)
        }
        .padding(24)
        .background(GyeolTheme.background)
    }
}
#endif
