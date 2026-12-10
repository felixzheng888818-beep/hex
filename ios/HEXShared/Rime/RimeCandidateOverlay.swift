import UIKit

@MainActor
final class RimeCandidateBarView: UIView {
    private let scrollView = UIScrollView()
    private let stackView = UIStackView()
    private let expandButton = UIButton(type: .system)
    var onSelectCandidate: ((Int, String) -> Void)?
    var onToggleExpand: (() -> Void)?
    var isExpanded = false {
        didSet {
            let iconName = isExpanded ? "chevron.up" : "chevron.down"
            expandButton.setImage(UIImage(systemName: iconName), for: .normal)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.16, alpha: 1.0) : UIColor(white: 0.94, alpha: 1.0) }

        scrollView.showsHorizontalScrollIndicator = false
        scrollView.alwaysBounceHorizontal = true
        addSubview(scrollView)

        stackView.axis = .horizontal
        stackView.spacing = 16
        stackView.alignment = .center
        stackView.layoutMargins = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        stackView.isLayoutMarginsRelativeArrangement = true
        scrollView.addSubview(stackView)

        expandButton.setImage(UIImage(systemName: "chevron.down"), for: .normal)
        expandButton.tintColor = .label
        expandButton.addTarget(self, action: #selector(handleExpand), for: .touchUpInside)
        addSubview(expandButton)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let btnW: CGFloat = 44
        expandButton.frame = CGRect(x: bounds.width - btnW, y: 0, width: btnW, height: bounds.height)
        scrollView.frame = CGRect(x: 0, y: 0, width: bounds.width - btnW, height: bounds.height)
        let contentW = stackView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).width
        stackView.frame = CGRect(x: 0, y: 0, width: max(scrollView.bounds.width, contentW), height: bounds.height)
        scrollView.contentSize = stackView.frame.size
    }

    func update(candidates: [RimeCandidateItem]) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (idx, item) in candidates.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(item.text, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 18, weight: idx == 0 ? .semibold : .regular)
            btn.setTitleColor(idx == 0 ? .systemBlue : .label, for: .normal)
            btn.tag = idx
            btn.addTarget(self, action: #selector(handleTap(_:)), for: .touchUpInside)
            stackView.addArrangedSubview(btn)
        }
        scrollView.setContentOffset(.zero, animated: false)
        setNeedsLayout()
    }

    @objc private func handleTap(_ sender: UIButton) {
        guard let title = sender.title(for: .normal) else { return }
        onSelectCandidate?(sender.tag, title)
    }

    @objc private func handleExpand() {
        onToggleExpand?()
    }
}

@MainActor
final class RimeCandidateGridView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    private var candidates: [RimeCandidateItem] = []
    private let collectionView: UICollectionView
    var onSelectCandidate: ((Int, String) -> Void)?

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 8
        layout.sectionInset = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)
        backgroundColor = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.16, alpha: 1.0) : UIColor(white: 0.94, alpha: 1.0) }
        collectionView.backgroundColor = .clear
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "Cell")
        addSubview(collectionView)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        collectionView.frame = bounds
    }

    func update(candidates: [RimeCandidateItem]) {
        self.candidates = candidates
        collectionView.reloadData()
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        candidates.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "Cell", for: indexPath)
        cell.contentView.subviews.forEach { $0.removeFromSuperview() }
        cell.contentView.backgroundColor = .tertiarySystemBackground
        cell.contentView.layer.cornerRadius = 8
        let label = UILabel(frame: cell.contentView.bounds)
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 18)
        label.text = candidates[indexPath.item].text
        cell.contentView.addSubview(label)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let text = candidates[indexPath.item].text as NSString
        let w = max(56, text.size(withAttributes: [.font: UIFont.systemFont(ofSize: 18)]).width + 24)
        return CGSize(width: min(w, max(60, collectionView.bounds.width - 24)), height: 40)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let item = candidates[indexPath.item]
        onSelectCandidate?(indexPath.item, item.text)
    }
}
