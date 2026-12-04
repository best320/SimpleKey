import SwiftUI
import UIKit

@main
struct SimpleKeyApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(model)
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var dictation = DictationModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                setupCard
                Card { DictationCard(model: dictation) }
                tipsCard
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 28)
            .padding(.bottom, 40)
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .onAppear { model.refreshPermissions() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppStyle.accent)
                        .frame(width: 54, height: 54)
                    Image(systemName: "keyboard")
                        .font(.system(size: 26, weight: .medium))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("简键")
                        .font(.system(size: 30, weight: .bold))
                    Text("十四键 · 全键盘 · 语音 · 剪贴板")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            Text("没有广告，没有会员，没有猜你喜欢。只做输入。")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var setupCard: some View {
        Card {
            HStack {
                Text("三步开始使用")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Button("键盘设置") { model.openKeyboardSettings() }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(AppStyle.accent)
            }

            StepRow(index: 1,
                    title: "添加键盘",
                    detail: "设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 简键",
                    done: false)
            StepRow(index: 2,
                    title: "允许完全访问",
                    detail: "点开「简键」，打开「允许完全访问」。剪贴板需要它才能工作。",
                    done: false)

            HStack(alignment: .top, spacing: 12) {
                StatusDot(done: model.voiceAuthorized)
                VStack(alignment: .leading, spacing: 6) {
                    Text("语音识别权限")
                        .font(.system(size: 15, weight: .semibold))
                    Text(model.voiceAuthorized ? "已允许，键盘里的麦克风可以直接用。" : "需要麦克风和语音识别权限，键盘内听写才可用。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !model.voiceAuthorized {
                        Button("授权麦克风与语音识别") {
                            model.requestVoicePermissions()
                        }
                        .buttonStyle(PillButtonStyle())
                        .padding(.top, 2)
                    }
                }
            }
        }
    }

    private var tipsCard: some View {
        Card {
            Text("使用说明")
                .font(.system(size: 16, weight: .semibold))

            tip("14", "14 键：每个键两个字母，正常拼写，从候选里选字。")
            tip("26", "26 键：标准全键盘，和电脑一样打字。")
            tip("◀", "空格：直接上屏第一个候选；长按 ⌫ 连续删除。")
            tip("🎤", "麦克风：在键盘内直接听写（需完全访问）。")
            tip("📋", "剪贴板：查看最近用过的内容，点一下粘贴。")
            tip("中", "中/英：一键切换；数字和符号页都在底部。")
        }
    }

    private func tip(_ badge: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(badge)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(AppStyle.accent)
                .frame(width: 30, height: 22)
                .background(AppStyle.accent.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text("v1.0 · 自签版")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
            Text("免费证书 7 天有效，到期后用 Sideloadly 重新签一次即可。")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.8))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 6)
    }
}
