import UIKit

@MainActor
extension FullKeyboardEngine {
    var composesChinese: Bool { language == .chineseSimplified }

    func typeRime(_ character: String) -> Bool {
        guard composesChinese, layerState.layer == .letters else { return false }
        let lower = character.lowercased()
        guard lower.count == 1, let first = lower.first, first >= "a", first <= "z" else {
            if RimeManager.shared.isComposing {
                commitRimeComposition()
            }
            return false
        }
        if spacePending {
            spaceBeforeNextWord(lower)
        }
        let oldPreedit = RimeManager.shared.currentPreedit
        let result = RimeManager.shared.inputCharacter(lower)
        replaceRimePreedit(old: oldPreedit, new: result.preedit)
        refreshSuggestions()
        return true
    }

    func deleteRimeBackward() -> Bool {
        guard composesChinese, RimeManager.shared.isComposing else { return false }
        let oldPreedit = RimeManager.shared.currentPreedit
        let result = RimeManager.shared.backspace()
        replaceRimePreedit(old: oldPreedit, new: result.preedit)
        refreshSuggestions()
        return true
    }

    func commitRimeComposition(selectedText: String? = nil) {
        guard RimeManager.shared.isComposing else { return }
        let oldPreedit = RimeManager.shared.currentPreedit
        let finalStr = selectedText ?? RimeManager.shared.commitCurrent() ?? ""
        RimeManager.shared.reset()
        replaceRimePreedit(old: oldPreedit, new: finalStr)
        refreshSuggestions()
    }

    private func replaceRimePreedit(old: String, new: String) {
        let oldChars = Array(old)
        let newChars = Array(new)
        var common = 0
        while common < oldChars.count, common < newChars.count, oldChars[common] == newChars[common] {
            common += 1
        }
        let deleted = oldChars.count - common
        let inserted = String(newChars[common...])
        for _ in 0..<deleted {
            target.deleteBackward()
        }
        if !inserted.isEmpty {
            target.insertText(inserted)
        }
        didEdit()
    }
}
