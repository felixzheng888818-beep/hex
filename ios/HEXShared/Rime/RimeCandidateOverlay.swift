if rimeCandidateBar.superview == nil {
    rimeCandidateBar.isHidden = true
    rimeCandidateBar.onSelectCandidate = { [weak self] idx, text in
        self?.isRimeGridExpanded = false
        self?.rimeCandidateGrid.isHidden = true
        self?.rimeCandidateBar.isExpanded = false
        if let committed = RimeManager.shared.selectCandidate(at: idx) {
            self?.engine.commitRimeComposition(selectedText: committed)
        } else {
            self?.engine.commitRimeComposition(selectedText: text)
        }
    }
    rimeCandidateBar.onToggleExpand = { [weak self] in
        guard let self else { return }
        self.isRimeGridExpanded.toggle()
        self.rimeCandidateBar.isExpanded = self.isRimeGridExpanded
        self.rimeCandidateGrid.isHidden = !self.isRimeGridExpanded
        if self.isRimeGridExpanded {
            self.rimeCandidateGrid.update(candidates: RimeManager.shared.candidates)
        }
    }
    addSubview(rimeCandidateBar)

    rimeCandidateGrid.isHidden = true
    rimeCandidateGrid.onSelectCandidate = { [weak self] idx, text in
        self?.isRimeGridExpanded = false
        self?.rimeCandidateGrid.isHidden = true
        self?.rimeCandidateBar.isExpanded = false
        if let committed = RimeManager.shared.selectCandidate(at: idx) {
            self?.engine.commitRimeComposition(selectedText: committed)
        } else {
            self?.engine.commitRimeComposition(selectedText: text)
        }
    }
    addSubview(rimeCandidateGrid)
}
rimeCandidateBar.frame = stripView.frame
rimeCandidateGrid.frame = content
