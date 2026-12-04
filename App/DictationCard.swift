import SwiftUI
import UIKit

final class DictationModel: ObservableObject {
    @Published var text = ""
    @Published var isRecording = false
    @Published var message: String?

    private let speech = SpeechDictation()

    init() {
        speech.onPartial = { [weak self] value in
            self?.text = value
        }
        speech.onFinal = { [weak self] value in
            self?.text = value
            self?.isRecording = false
        }
        speech.onState = { [weak self] state in
            switch state {
            case .listening:
                self?.isRecording = true
            case .idle:
                self?.isRecording = false
            case .error(let text):
                self?.message = text
                self?.isRecording = false
            }
        }
    }

    func toggle() {
        if speech.isListening {
            speech.stop()
            return
        }
        guard SpeechDictation.isAuthorized else {
            message = nil
            speech.requestPermissions { [weak self] granted in
                guard let self = self else { return }
                if granted {
                    self.text = ""
                    self.speech.start(locale: "zh-CN")
                } else {
                    self.message = "需要麦克风和语音识别权限，请到系统设置里打开"
                }
            }
            return
        }
        text = ""
        message = nil
        speech.start(locale: "zh-CN")
    }

    func copy() {
        guard !text.isEmpty else { return }
        UIPasteboard.general.string = text
        message = "已复制，回到键盘点「剪贴板」粘贴"
    }

    func clear() {
        text = ""
    }
}

struct DictationCard: View {
    @ObservedObject var model: DictationModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("语音听写")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Text(model.isRecording ? "正在听…" : "在主 App 里转文字")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 16) {
                Button(action: model.toggle) {
                    ZStack {
                        Circle()
                            .fill(model.isRecording ? Color.red : AppStyle.accent)
                            .frame(width: 64, height: 64)
                        Image(systemName: model.isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(.white)
                    }
                }
                .buttonStyle(PlainButtonStyle())

                if model.text.isEmpty {
                    Text("点一下开始说话。识别结果会出现在这里，复制后回到任意输入框粘贴。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(model.text)
                        .font(.system(size: 16))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !model.text.isEmpty {
                HStack(spacing: 10) {
                    Button("复制") { model.copy() }
                        .buttonStyle(PillButtonStyle())
                    Button("清空") { model.clear() }
                        .buttonStyle(PillButtonStyle(filled: false))
                }
            }

            if let message = model.message {
                Text(message)
                    .font(.system(size: 12))
                    .foregroundColor(AppStyle.accent)
            }
        }
    }
}

struct PillButtonStyle: ButtonStyle {
    var filled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(filled ? .white : AppStyle.accent)
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(filled ? AppStyle.accent : AppStyle.accent.opacity(0.12))
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
