import UIKit

class ViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let title = UILabel()
        title.text = "AXE Keyboard"
        title.textColor = .white
        title.font = .boldSystemFont(ofSize: 28)
        title.translatesAutoresizingMaskIntoConstraints = false

        let info = UILabel()
        info.text = "1. Settings kholo\n2. General > Keyboard > Keyboards\n3. Add New Keyboard > AXE chuno\n4. Bas itna hi, Full Access ki zaroorat nahi"
        info.textColor = .lightGray
        info.numberOfLines = 0
        info.font = .systemFont(ofSize: 16)
        info.translatesAutoresizingMaskIntoConstraints = false

        let button = UIButton(type: .system)
        button.setTitle("Open Settings", for: .normal)
        button.backgroundColor = UIColor(red: 0.49, green: 0.3, blue: 1.0, alpha: 1)
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 12
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(openSettings), for: .touchUpInside)

        view.addSubview(title)
        view.addSubview(info)
        view.addSubview(button)

        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 60),
            title.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),

            info.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 20),
            info.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            info.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            button.topAnchor.constraint(equalTo: info.bottomAnchor, constant: 30),
            button.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            button.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            button.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    @objc func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
