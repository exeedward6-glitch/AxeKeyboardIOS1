import UIKit

final class KeyboardViewController: UIInputViewController {

    private let defaults = UserDefaults.standard
    private var wordSet = Set<String>()
    private var prefixSet = Set<String>()

    private var autoNums = false
    private var autoAlpha = false
    private var autoWords = false
    private var numLen = 5
    private var alphaLen = 1
    private var shift = false
    private var caps = false
    private var lastShiftAt: TimeInterval = 0
    private var numMode = false
    private var menuOpen = false
    private var buf = ""

    private var stack: UIStackView!

    override func viewDidLoad() {
        super.viewDidLoad()
        autoNums = defaults.bool(forKey: "n")
        autoAlpha = defaults.bool(forKey: "a")
        autoWords = defaults.bool(forKey: "w")
        let nl = defaults.integer(forKey: "nl"); numLen = nl == 0 ? 5 : max(1, min(9, nl))
        let al = defaults.integer(forKey: "al"); alphaLen = al == 0 ? 1 : max(1, min(9, al))

        loadWords()

        view.backgroundColor = UIColor(red: 0.055, green: 0.059, blue: 0.102, alpha: 1)

        stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 5
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6)
        ])

        build()
    }

    private func loadWords() {
        guard let path = Bundle(for: KeyboardViewController.self).path(forResource: "words", ofType: "txt"),
              let text = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        let list = text.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty }
        wordSet = Set(list)
        for w in list {
            for n in 1..<w.count { prefixSet.insert(String(w.prefix(n))) }
        }
    }

    private func isCompleteWord(_ w: String) -> Bool {
        wordSet.contains(w) && !prefixSet.contains(w)
    }

    private func row() -> UIStackView {
        let r = UIStackView()
        r.axis = .horizontal
        r.spacing = 5
        r.distribution = .fillEqually
        return r
    }

    private func key(_ title: String, bg: UIColor = UIColor(white: 0.14, alpha: 1), fg: UIColor = .white, size: CGFloat = 18, action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.setTitleColor(fg, for: .normal)
        b.titleLabel?.font = .boldSystemFont(ofSize: size)
        b.backgroundColor = bg
        b.layer.cornerRadius = 8
        b.heightAnchor.constraint(equalToConstant: 42).isActive = true
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return b
    }

    private func pill(_ name: String, on: Bool, action: @escaping () -> Void) -> UIButton {
        let onC = UIColor(red: 0.12, green: 0.88, blue: 0.46, alpha: 1)
        let offC = UIColor(white: 0.18, alpha: 1)
        return key("\(name) \(on ? "ON" : "OFF")", bg: on ? onC : offC, fg: on ? .black : .lightGray, size: 12, action: action)
    }

    private func chipsRow(current: Int, isNum: Bool) -> UIStackView {
        let r = row()
        for i in 1...9 {
            let sel = i == current
            let b = key("\(i)", bg: sel ? UIColor(red: 0.12, green: 0.88, blue: 0.46, alpha: 1) : UIColor(white: 0.18, alpha: 1), fg: sel ? .black : .white, size: 13) { [weak self] in
                guard let self = self else { return }
                if isNum { self.numLen = i; self.defaults.set(i, forKey: "nl") }
                else { self.alphaLen = i; self.defaults.set(i, forKey: "al") }
                self.build()
            }
            r.addArrangedSubview(b)
        }
        return r
    }

    private func build() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let top = row()
        top.addArrangedSubview(pill("NUMS", on: autoNums) { [weak self] in
            guard let self = self else { return }
            self.autoNums.toggle(); self.defaults.set(self.autoNums, forKey: "n"); self.build()
        })
        top.addArrangedSubview(pill("ALPHA", on: autoAlpha) { [weak self] in
            guard let self = self else { return }
            self.autoAlpha.toggle()
            if self.autoAlpha { self.autoWords = false; self.defaults.set(false, forKey: "w") }
            self.defaults.set(self.autoAlpha, forKey: "a"); self.build()
        })
        top.addArrangedSubview(pill("WORDS", on: autoWords) { [weak self] in
            guard let self = self else { return }
            self.autoWords.toggle()
            if self.autoWords { self.autoAlpha = false; self.defaults.set(false, forKey: "a") }
            self.defaults.set(self.autoWords, forKey: "w"); self.build()
        })
        top.addArrangedSubview(key(menuOpen ? "▲" : "⚙", bg: UIColor(white: 0.2, alpha: 1), size: 15) { [weak self] in
            guard let self = self else { return }
            self.menuOpen.toggle(); self.build()
        })
        stack.addArrangedSubview(top)

        if menuOpen {
            stack.addArrangedSubview(chipsRow(current: numLen, isNum: true))
            stack.addArrangedSubview(chipsRow(current: alphaLen, isNum: false))
        }

        if numMode {
            stack.addArrangedSubview(makeRow(["1","2","3"], extra: key("⌫", bg: UIColor(white: 0.2, alpha: 1)) { [weak self] in self?.delete() }))
            stack.addArrangedSubview(makeRow(["4","5","6"], extra: key("➤", bg: UIColor(red: 0.49, green: 0.3, blue: 1, alpha: 1)) { [weak self] in self?.send() }))
            stack.addArrangedSubview(makeRow(["7","8","9"], extra: key(".") { [weak self] in self?.type(".") }))
            let last = row()
            last.addArrangedSubview(key("ABC", bg: UIColor(white: 0.2, alpha: 1)) { [weak self] in self?.numMode = false; self?.buf = ""; self?.build() })
            last.addArrangedSubview(key("0") { [weak self] in self?.type("0") })
            last.addArrangedSubview(key("🌐", bg: UIColor(white: 0.2, alpha: 1)) { [weak self] in self?.advanceToNextInputMode() })
            last.addArrangedSubview(key("space", fg: .lightGray) { [weak self] in self?.space() })
            stack.addArrangedSubview(last)
        } else {
            let r1 = row()
            for c in "qwertyuiop" { r1.addArrangedSubview(letterKey(c)) }
            stack.addArrangedSubview(r1)

            let r2 = row()
            for c in "asdfghjkl" { r2.addArrangedSubview(letterKey(c)) }
            stack.addArrangedSubview(r2)

            let r3 = row()
            r3.addArrangedSubview(key(caps ? "CAPS" : (shift ? "⬆" : "⇧"), bg: (shift || caps) ? UIColor(red: 0.49, green: 0.3, blue: 1, alpha: 1) : UIColor(white: 0.2, alpha: 1), size: caps ? 11 : 18) { [weak self] in self?.tapShift() })
            for c in "zxcvbnm" { r3.addArrangedSubview(letterKey(c)) }
            r3.addArrangedSubview(key("⌫", bg: UIColor(white: 0.2, alpha: 1)) { [weak self] in self?.delete() })
            stack.addArrangedSubview(r3)

            let r4 = row()
            r4.addArrangedSubview(key("123", bg: UIColor(white: 0.2, alpha: 1), size: 14) { [weak self] in self?.numMode = true; self?.buf = ""; self?.build() })
            r4.addArrangedSubview(key("🌐", bg: UIColor(white: 0.2, alpha: 1)) { [weak self] in self?.advanceToNextInputMode() })
            r4.addArrangedSubview(key("space", fg: .lightGray) { [weak self] in self?.space() })
            r4.addArrangedSubview(key("➤", bg: UIColor(red: 0.49, green: 0.3, blue: 1, alpha: 1)) { [weak self] in self?.send() })
            stack.addArrangedSubview(r4)
        }
    }

    private func makeRow(_ labels: [String], extra: UIButton) -> UIStackView {
        let r = row()
        for l in labels { r.addArrangedSubview(key(l, size: 20) { [weak self] in self?.type(l) }) }
        r.addArrangedSubview(extra)
        return r
    }

    private func letterKey(_ c: Character) -> UIButton {
        let up = shift || caps
        let s = up ? String(c).uppercased() : String(c)
        return key(s) { [weak self] in self?.typeLetter(s) }
    }

    private func tapShift() {
        let now = Date().timeIntervalSince1970
        if caps { caps = false; shift = false }
        else if shift && now - lastShiftAt < 0.4 { caps = true }
        else { shift.toggle() }
        lastShiftAt = now
        build()
    }

    private func typeLetter(_ s: String) {
        textDocumentProxy.insertText(s)
        if shift && !caps { shift = false; build() }
        buf += s.lowercased()
        if autoAlpha {
            if buf.count == alphaLen { send() }
        } else if autoWords && isCompleteWord(buf) {
            send()
        }
    }

    private func type(_ s: String) {
        textDocumentProxy.insertText(s)
        buf += s
        if numMode && autoNums && buf.count == numLen { send() }
    }

    private func delete() {
        textDocumentProxy.deleteBackward()
        if !buf.isEmpty { buf.removeLast() }
    }

    private func space() {
        textDocumentProxy.insertText(" ")
        buf = ""
    }

    private func send() {
        textDocumentProxy.insertText("\n")
        buf = ""
    }
}
