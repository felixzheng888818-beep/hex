import Foundation

@MainActor
final class RimeManager {
    static let shared = RimeManager()
    private var isBooted = false
    private var rawBuffer: String = ""
    private(set) var currentPreedit: String = ""
    private(set) var candidates: [RimeCandidateItem] = []

    var isComposing: Bool { !currentPreedit.isEmpty || !rawBuffer.isEmpty }

    func ensureStarted() {
        guard !isBooted else { return }
        isBooted = true
        guard let sharedDir = Bundle.main.resourceURL?.appendingPathComponent("RimeData").path else { return }
        let userDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RimeUser", isDirectory: true)
        try? FileManager.default.createDirectory(at: userDir, withIntermediateDirectories: true)
        RimeBridge.shared().setup(withSharedDataDir: sharedDir, userDataDir: userDir.path)
    }

    func inputCharacter(_ char: String) -> (committed: String?, preedit: String, candidates: [RimeCandidateItem]) {
        ensureStarted()
        let lower = char.lowercased()
        rawBuffer.append(lower)
        guard let scalar = lower.unicodeScalars.first else {
            currentPreedit = rawBuffer
            return (nil, currentPreedit, candidates)
        }
        _ = RimeBridge.shared().processKeyCode(Int32(scalar.value), modifier: 0)
        return syncState()
    }

    func backspace() -> (preedit: String, candidates: [RimeCandidateItem]) {
        ensureStarted()
        if !rawBuffer.isEmpty {
            rawBuffer.removeLast()
        }
        // X11 KeySym for BackSpace = 0xff08
        _ = RimeBridge.shared().processKeyCode(0xff08, modifier: 0)
        let state = syncState()
        return (state.preedit, state.candidates)
    }

    func selectCandidate(at index: Int) -> String? {
        ensureStarted()
        if let text = RimeBridge.shared().selectCandidate(at: index) {
            rawBuffer = ""
            currentPreedit = ""
            candidates = []
            return text
        }
        if index < candidates.count {
            let text = candidates[index].text
            reset()
            return text
        }
        return nil
    }

    func commitCurrent() -> String? {
        ensureStarted()
        if let text = RimeManager.shared.candidates.first?.text, !text.isEmpty {
            reset()
            return text
        }
        if let text = RimeBridge.shared().commitComposition(), !text.isEmpty {
            reset()
            return text
        }
        let fallback = rawBuffer.isEmpty ? currentPreedit : rawBuffer
        reset()
        return fallback.isEmpty ? nil : fallback
    }

    func reset() {
        RimeBridge.shared().clearComposition()
        rawBuffer = ""
        currentPreedit = ""
        candidates = []
    }

    private func syncState() -> (committed: String?, preedit: String, candidates: [RimeCandidateItem]) {
        if let ctx = RimeBridge.shared().currentContext(), !ctx.preedit.isEmpty {
            currentPreedit = ctx.preedit
            candidates = ctx.candidates
        } else {
            currentPreedit = rawBuffer
            if !rawBuffer.isEmpty {
                let fallbackItem = RimeCandidateItem()
                fallbackItem.text = rawBuffer
                fallbackItem.index = 0
                candidates = [fallbackItem]
            } else {
                candidates = []
            }
        }
        return (nil, currentPreedit, candidates)
    }
}
