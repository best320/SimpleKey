import Foundation
import Speech
import AVFoundation

/// Records the microphone and turns speech into text.
/// Used both by the keyboard extension and by the containing app.
final class SpeechDictation {
    enum State: Equatable {
        case idle
        case listening
        case error(String)
    }

    var onState: ((State) -> Void)?
    var onPartial: ((String) -> Void)?
    var onFinal: ((String) -> Void)?

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var lastText = ""
    private var tapInstalled = false

    private(set) var isListening = false

    static var isAuthorized: Bool {
        let speech = SFSpeechRecognizer.authorizationStatus() == .authorized
        let mic = AVAudioSession.sharedInstance().recordPermission == .granted
        return speech && mic
    }

    func requestPermissions(_ completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            let speechOK = status == .authorized
            AVAudioSession.sharedInstance().requestRecordPermission { micOK in
                DispatchQueue.main.async {
                    completion(speechOK && micOK)
                }
            }
        }
    }

    func start(locale: String = "zh-CN") {
        guard !isListening else { return }
        lastText = ""

        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            onState?(.error("请先在「简键」App 里允许语音识别"))
            return
        }
        guard AVAudioSession.sharedInstance().recordPermission == .granted else {
            onState?(.error("请先在「简键」App 里允许麦克风"))
            return
        }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale)),
              recognizer.isAvailable else {
            onState?(.error("语音识别暂时不可用，请稍后再试"))
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if #available(iOS 16.0, *) {
            request.addsPunctuation = true
        }
        recognitionRequest = request

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            onState?(.error("麦克风被占用，请稍后再试"))
            return
        }

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else {
            onState?(.error("没有可用的麦克风"))
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            return
        }

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        tapInstalled = true

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            cleanup()
            onState?(.error("麦克风启动失败"))
            return
        }

        isListening = true
        onState?(.listening)

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                let text = result.bestTranscription.formattedString
                self.lastText = text
                DispatchQueue.main.async {
                    self.onPartial?(text)
                }
                if result.isFinal {
                    self.finish(with: text)
                    return
                }
            }

            if let error = error {
                guard self.isListening else { return }
                let code = (error as NSError).code
                if code == 203 {
                    self.fail("没有听清，请再说一次")
                } else {
                    self.fail("语音识别失败，请重试")
                }
            }
        }
    }

    func stop() {
        guard isListening else { return }
        isListening = false

        let text = lastText.trimmingCharacters(in: .whitespacesAndNewlines)
        cleanup()
        onState?(.idle)

        if text.isEmpty {
            onState?(.error("没有听到内容"))
        } else {
            onFinal?(text)
        }
    }

    func cancel() {
        guard isListening else { return }
        isListening = false
        cleanup()
        onState?(.idle)
    }

    private func finish(with text: String) {
        guard isListening else { return }
        isListening = false
        cleanup()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        DispatchQueue.main.async {
            self.onState?(.idle)
            if !trimmed.isEmpty {
                self.onFinal?(trimmed)
            }
        }
    }

    private func fail(_ message: String) {
        isListening = false
        cleanup()
        DispatchQueue.main.async {
            self.onState?(.error(message))
        }
    }

    private func cleanup() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        if tapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
