import AppKit
import MacMagnetCore
import SwiftUI

struct LivePreviewCanvas: View {
    let zone: SnapZone
    let rule: ZoneRule

    private var referenceVisibleFrame: CGRect {
        let frame = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        return CGRect(origin: .zero, size: frame.size)
    }

    var body: some View {
        let screenRect = referenceVisibleFrame
        let targetAppKit = SnapFrameCalculator.targetFrame(for: rule, in: screenRect)
        let aspectRatio = max(screenRect.width / max(screenRect.height, 1), 1.0)

        VStack(spacing: 6) {
            GeometryReader { geo in
                let scaleX = geo.size.width / max(screenRect.width, 1)
                let scaleY = geo.size.height / max(screenRect.height, 1)

                // Convert AppKit bottom-left Y-up into SwiftUI top-left Y-down
                let targetWidth = targetAppKit.width * scaleX
                let targetHeight = targetAppKit.height * scaleY
                let targetX = targetAppKit.minX * scaleX
                let targetY = (screenRect.height - targetAppKit.maxY) * scaleY

                ZStack(alignment: .topLeading) {
                    // Desktop screen surface
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(nsColor: .windowBackgroundColor))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.secondary.opacity(0.35), lineWidth: 1)
                        )

                    // Subtle menu bar strip
                    Rectangle()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 10)
                        .clipShape(
                            UnevenRoundedRectangle(
                                topLeadingRadius: 8,
                                bottomLeadingRadius: 0,
                                bottomTrailingRadius: 0,
                                topTrailingRadius: 8
                            )
                        )

                    // Target window preview
                    if rule.enabled {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.accentColor.opacity(0.22))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.accentColor, lineWidth: 1.5)
                            )
                            .overlay(alignment: .topLeading) {
                                HStack(spacing: 3) {
                                    Circle().fill(Color.red.opacity(0.7)).frame(width: 5, height: 5)
                                    Circle().fill(Color.yellow.opacity(0.7)).frame(width: 5, height: 5)
                                    Circle().fill(Color.green.opacity(0.7)).frame(width: 5, height: 5)
                                }
                                .padding(5)
                            }
                            .frame(width: max(targetWidth, 8), height: max(targetHeight, 8))
                            .offset(x: targetX, y: targetY)
                            .animation(.easeOut(duration: 0.12), value: targetAppKit)
                    } else {
                        Text("Zone Disabled")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .aspectRatio(aspectRatio, contentMode: .fit)
            .frame(maxHeight: 165)

            HStack {
                Text("Screen: \(Int(screenRect.width)) × \(Int(screenRect.height)) pt")
                Spacer()
                if rule.enabled {
                    Text("Target: \(Int(targetAppKit.width)) × \(Int(targetAppKit.height)) pt")
                } else {
                    Text("Disabled")
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
}
