import Foundation

@MainActor
final class RimeManager {
    static let shared = RimeManager()
    private var isBooted = false
    private(set) var currentPreedit: String = ""
    private(set) var candidates: [RimeCandidateItem] = []

    var isComposing: Bool { !currentPreedit.isEmpty }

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
        guard let scalar = char.lowercased().unicodeScalars.first else {
            return (nil, currentPreedit, candidates)
        }
        _ = RimeBridge.shared().processKeyCode(Int32(scalar.value), modifier: 0)
        return syncState()
    }

    func backspace() -> (preedit: String, candidates: [RimeCandidateItem]) {
        ensureStarted()
        // X11 KeySym for BackSpace = 0xff08
        _ = RimeBridge.shared().processKeyCode(0xff08, modifier: 0)
        let state = syncState()
        return (state.preedit, state.candidates)
    }

    func selectCandidate(at index: Int) -> String? {
        ensureStarted()
        if let text = RimeBridge.shared().selectCandidate(at: index) {
            _ = syncState()
            return text
        }
        return nil
    }

    func commitCurrent() -> String? {
        ensureStarted()
        if let text = RimeBridge.shared().commitComposition() {
            currentPreedit = ""
            candidates = []
            return text
        }
        let fallback = currentPreedit
        reset()
        return fallback.isEmpty ? nil : fallback
    }

    func reset() {
        RimeBridge.shared().clearComposition()
        currentPreedit = ""
        candidates = []
    }

    private func syncState() -> (committed: String?, preedit: String, candidates: [RimeCandidateItem]) {
        if let ctx = RimeBridge.shared().currentContext() {
            currentPreedit = ctx.preedit
            candidates = ctx.candidates
        } else {
            currentPreedit = ""
            candidates = []
        }
        return (nil, currentPreedit, candidates)
    }
}
