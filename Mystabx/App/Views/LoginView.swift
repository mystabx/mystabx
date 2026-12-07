//
//  LoginView.swift
//  mystabx
//
//  Layout/气质对照历史 Vue：
//  - ui/src/views/auth/LoginView.vue @ 2f2506c
//  - ui/src/styles/auth-page.css / auth-base.css @ 2f2506c
//

import SwiftUI

struct LoginView: View {
    @Bindable var session: AuthSessionController

    @State private var username: String = "owner"
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 960
            HStack(spacing: 0) {
                if wide {
                    brandPanel
                        .frame(width: geo.size.width * 0.618034)
                }
                formPanel
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ignoredSafeAreaForWindow()
    }
}

// MARK: - Brand panel (left)

private extension LoginView {
    var brandPanel: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 7 / 255, green: 17 / 255, blue: 31 / 255),
                    Color(red: 12 / 255, green: 31 / 255, blue: 61 / 255),
                    Color(red: 16 / 255, green: 48 / 255, blue: 84 / 255),
                    Color(red: 10 / 255, green: 22 / 255, blue: 40 / 255)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            brandOrbs
            brandGrid

            VStack(alignment: .leading, spacing: 0) {
                Image("WordmarkLight")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 26)
                    .frame(maxWidth: 168, alignment: .leading)
                    .padding(.bottom, 28)

                Text("期货量化交易平台")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(red: 183 / 255, green: 220 / 255, blue: 1))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(red: 105 / 255, green: 177 / 255, blue: 1).opacity(0.12))
                    .overlay(
                        Capsule().stroke(Color(red: 105 / 255, green: 177 / 255, blue: 1).opacity(0.18), lineWidth: 1)
                    )
                    .clipShape(Capsule())
                    .padding(.bottom, 18)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 0) {
                        Text("让行情")
                            .foregroundStyle(.white)
                        Text("看得清")
                            .foregroundStyle(gradientText)
                    }
                    HStack(spacing: 0) {
                        Text("让策略")
                            .foregroundStyle(.white)
                        Text("跑得稳")
                            .foregroundStyle(gradientText)
                    }
                }
                .font(.system(size: 32, weight: .semibold))
                .padding(.bottom, 14)

                Text("面向商品期货的本地量化平台：CTP 行情与交易同进程，一份策略跑通回测与实盘，风控独立于策略与界面。")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineSpacing(4)
                    .padding(.bottom, 18)

                HStack(spacing: 8) {
                    ForEach(["行情接入", "策略回测", "模拟交易", "风控护栏"], id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.78))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.06))
                            .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
                            .clipShape(Capsule())
                    }
                }
                .padding(.bottom, 22)

                VStack(spacing: 10) {
                    featureRow(
                        systemImage: "desktopcomputer",
                        title: "行情与交易同进程",
                        detail: "CTP 行情、下单、回报与持仓资金都在核心进程内，回调线程只投递事件、不阻塞。"
                    )
                    featureRow(
                        systemImage: "chart.line.uptrend.xyaxis",
                        title: "策略回测与实盘同源",
                        detail: "回测和实盘共用一份策略实现与订单状态机，只替换数据源和执行器。"
                    )
                    featureRow(
                        systemImage: "chart.bar.xaxis",
                        title: "回测口径可复现",
                        detail: "t+1 开盘成交、手续费与滑点、涨跌停与保证金建模，成本占毛利过高直接否决。"
                    )
                    featureRow(
                        systemImage: "shield.checkered",
                        title: "风控独立可兜底",
                        detail: "Guardian 参数只读本地配置，超限或断线自动只平不开，不依赖界面与策略。"
                    )
                }

                Spacer(minLength: 16)

                HStack(spacing: 10) {
                    Text("© 2026 mystabx")
                    Rectangle()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: 1, height: 12)
                    Text("行情 · 策略 · 风控")
                }
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.34))
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 36)
            .frame(maxWidth: 540, alignment: .leading)
        }
        .clipped()
    }

    var gradientText: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 125 / 255, green: 232 / 255, blue: 226 / 255),
                Color(red: 105 / 255, green: 177 / 255, blue: 1),
                Color(red: 145 / 255, green: 202 / 255, blue: 1)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    var brandOrbs: some View {
        ZStack {
            Circle()
                .fill(Color(red: 22 / 255, green: 119 / 255, blue: 1).opacity(0.25))
                .frame(width: 360, height: 360)
                .blur(radius: 80)
                .offset(x: 160, y: -120)
            Circle()
                .fill(Color(red: 54 / 255, green: 207 / 255, blue: 201 / 255).opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: -140, y: 180)
            Circle()
                .fill(Color(red: 145 / 255, green: 202 / 255, blue: 1).opacity(0.12))
                .frame(width: 220, height: 220)
                .blur(radius: 70)
                .offset(x: 80, y: 40)
        }
        .allowsHitTesting(false)
    }

    var brandGrid: some View {
        Canvas { context, size in
            let step: CGFloat = 48
            var path = Path()
            var x: CGFloat = 0
            while x <= size.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                x += step
            }
            var y: CGFloat = 0
            while y <= size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += step
            }
            context.stroke(path, with: .color(.white.opacity(0.03)), lineWidth: 1)
        }
        .mask(
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
        )
        .allowsHitTesting(false)
    }

    func featureRow(systemImage: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(red: 125 / 255, green: 232 / 255, blue: 226 / 255))
                .frame(width: 38, height: 38)
                .background(Color(red: 54 / 255, green: 207 / 255, blue: 201 / 255).opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(red: 54 / 255, green: 207 / 255, blue: 201 / 255).opacity(0.16), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.94))
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.52))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.06), Color.white.opacity(0.03)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Form panel (right)

private extension LoginView {
    var formPanel: some View {
        ZStack(alignment: .topTrailing) {
            (colorScheme == .dark ? Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255) : Color.white)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 24)

                VStack(alignment: .leading, spacing: 0) {
                    Text("欢迎回来！")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(red: 22 / 255, green: 119 / 255, blue: 1))
                        .padding(.bottom, 10)

                    Image(colorScheme == .dark ? "WordmarkLight" : "WordmarkDark")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 64)
                        .frame(maxWidth: 320)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 6)

                    Text("登录您的账户，进入 mystabx 交易台")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.bottom, 18)

                    authField(
                        systemImage: "person",
                        placeholder: "请输入用户名",
                        text: $username,
                        isSecure: false
                    )
                    .padding(.bottom, 12)

                    ZStack(alignment: .trailing) {
                        authField(
                            systemImage: "lock",
                            placeholder: "请输入密码",
                            text: $password,
                            isSecure: !showPassword
                        )
                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .foregroundStyle(Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255))
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 14)
                        .help(showPassword ? "隐藏密码" : "显示密码")
                    }
                    .padding(.bottom, 8)

                    if !session.errorMessage.isEmpty {
                        Text(session.errorMessage)
                            .font(.system(size: 12))
                            .foregroundStyle(Color(red: 220 / 255, green: 38 / 255, blue: 38 / 255))
                            .padding(.bottom, 8)
                    }

                    Button {
                        Task { await session.login(username: username, password: password) }
                    } label: {
                        Text(session.isAuthenticating ? "验证中…" : "登 录")
                            .font(.system(size: 14, weight: .semibold))
                            .tracking(1.2)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .foregroundStyle(.white)
                            .background(
                                LinearGradient(
                                    colors: [
                                        Color(red: 22 / 255, green: 119 / 255, blue: 1),
                                        Color(red: 9 / 255, green: 88 / 255, blue: 217 / 255)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .shadow(color: Color(red: 22 / 255, green: 119 / 255, blue: 1).opacity(0.28), radius: 10, y: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(session.isAuthenticating)
                    .padding(.top, 6)

                    infoNotice
                        .padding(.top, 16)

                    Text("本地账号 owner · 演示密码 mystabx · 口令仅存 HMAC-SHA256 哈希")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255))
                        .padding(.top, 16)
                        .frame(maxWidth: .infinity)

                    Text("mystabx")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .frame(maxWidth: 380)
                .padding(.horizontal, 28)

                Spacer(minLength: 24)
            }
        }
    }

    func authField(
        systemImage: String,
        placeholder: String,
        text: Binding<String>,
        isSecure: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(Color(red: 22 / 255, green: 119 / 255, blue: 1).opacity(0.85))
                .frame(width: 18)
            Group {
                if isSecure {
                    SecureField(placeholder, text: text)
                } else {
                    TextField(placeholder, text: text)
                }
            }
            .textFieldStyle(.plain)
            .font(.system(size: 15))
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
        .background(Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(red: 226 / 255, green: 232 / 255, blue: 240 / 255), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    var infoNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "info.circle")
                    .foregroundStyle(Color(red: 22 / 255, green: 119 / 255, blue: 1))
                    .frame(width: 32, height: 32)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(red: 22 / 255, green: 119 / 255, blue: 1).opacity(0.14),
                                Color(red: 54 / 255, green: 207 / 255, blue: 201 / 255).opacity(0.1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Text("登录后您可以")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 30 / 255, green: 64 / 255, blue: 175 / 255))
            }

            VStack(alignment: .leading, spacing: 6) {
                bullet("查看实时行情与 K 线，掌握合约盘口与成交变化")
                bullet("管理策略与回测，运行 CTA 策略并查看回测报告")
                bullet("核对持仓与资金，追踪委托、成交与当日盈亏")
                bullet("配置风控规则，调整限额、频率与只平不开策略")
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 239 / 255, green: 246 / 255, blue: 1).opacity(0.96),
                    Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255).opacity(0.92)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(alignment: .top) {
            LinearGradient(
                colors: [
                    Color(red: 22 / 255, green: 119 / 255, blue: 1),
                    Color(red: 54 / 255, green: 207 / 255, blue: 201 / 255),
                    Color(red: 105 / 255, green: 177 / 255, blue: 1)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 2)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(red: 191 / 255, green: 219 / 255, blue: 254 / 255).opacity(0.75), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
                .foregroundStyle(Color(red: 22 / 255, green: 119 / 255, blue: 1))
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(Color(red: 51 / 255, green: 65 / 255, blue: 85 / 255))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private extension View {
    func ignoredSafeAreaForWindow() -> some View {
        ignoresSafeArea()
    }
}

#Preview {
    LoginView(session: AuthSessionController())
        .frame(width: 1200, height: 800)
}
