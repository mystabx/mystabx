//
//  PlaceholderPageView.swift
//  mystabx
//
//  Shell-first content: title + doc-aligned summary; business UI comes later.
//

import SwiftUI

struct PlaceholderPageView: View {
    @Environment(AppThemeController.self) private var theme

    let route: MainRoute

    private var isDark: Bool { theme.mode == .dark }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: route.systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 40, height: 40)
                    .background(accent.opacity(isDark ? 0.16 : 0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 4) {
                    Text(route.title)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(primaryText)
                    Text(route.docAnchor)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(secondaryText)
                }

                Spacer(minLength: 0)
            }
            .padding(.bottom, 20)

            Text(route.placeholderSummary)
                .font(.system(size: 14))
                .foregroundStyle(secondaryText)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 24)

            Text("业务 UI 尚未接入 · 先壳后业务")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(mutedText)
        }
        .padding(.horizontal, 36)
        .padding(.top, 28)
        .padding(.bottom, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(pageBackground)
    }

    private var accent: Color {
        Color(red: 22 / 255, green: 119 / 255, blue: 1)
    }

    private var primaryText: Color {
        isDark
            ? Color(red: 241 / 255, green: 245 / 255, blue: 249 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    private var secondaryText: Color {
        isDark
            ? Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
            : Color(red: 71 / 255, green: 85 / 255, blue: 105 / 255)
    }

    private var mutedText: Color {
        isDark
            ? Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
            : Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
    }

    private var pageBackground: some View {
        Group {
            if isDark {
                LinearGradient(
                    colors: [
                        Color(red: 12 / 255, green: 20 / 255, blue: 36 / 255),
                        Color(red: 17 / 255, green: 24 / 255, blue: 39 / 255),
                        Color(red: 11 / 255, green: 18 / 255, blue: 32 / 255)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    PlaceholderPageView(route: .workbench)
        .environment(AppThemeController())
        .frame(width: 720, height: 480)
}
