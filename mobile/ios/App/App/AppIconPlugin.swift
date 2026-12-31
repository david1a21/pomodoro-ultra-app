import UIKit
import Capacitor

@objc(AppIconPlugin)
public class AppIconPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "AppIconPlugin"
    public let jsName = "AppIcon"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "setIcon", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getIcon", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "createShortcut", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "startShortcutListener", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "consumeShortcut", returnType: CAPPluginReturnPromise)
    ]

    private var shortcutObserver: NSObjectProtocol?

    private let idToName: [String: String?] = [
        "classic": nil,
        "sakura": "AppIconSakura",
        "mint": "AppIconMint",
        "sky": "AppIconSky",
        "lavender": "AppIconLavender",
        "midnight": "AppIconMidnight",
        "kraft": "AppIconKraft",
        "minimal": "AppIconMinimal",
        "coffee": "AppIconCoffee",
        "pixel": "AppIconPixel"
    ]

    @objc func setIcon(_ call: CAPPluginCall) {
        let id = call.getString("id") ?? "classic"
        guard let targetOpt = idToName[id] else { call.reject("未知图标"); return }
        DispatchQueue.main.async {
            guard UIApplication.shared.supportsAlternateIcons else {
                call.reject("当前系统不支持切换图标")
                return
            }
            UIApplication.shared.setAlternateIconName(targetOpt) { err in
                if let err = err {
                    call.reject("切换失败：" + err.localizedDescription)
                } else {
                    UserDefaults.standard.set(id, forKey: "pomo_icon_id")
                    call.resolve(["ok": true, "id": id])
                }
            }
        }
    }

    @objc func getIcon(_ call: CAPPluginCall) {
        let current = UIApplication.shared.alternateIconName
        var id = UserDefaults.standard.string(forKey: "pomo_icon_id") ?? "classic"
        if current == nil { id = "classic" }
        for (k, v) in idToName where v == current { id = k }
        call.resolve(["id": id])
    }

    @objc func startShortcutListener(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { call.resolve(["ok": true]); return }
            if self.shortcutObserver == nil {
                self.shortcutObserver = NotificationCenter.default.addObserver(
                    forName: Notification.Name("PomoShortcutAction"),
                    object: nil,
                    queue: .main
                ) { [weak self] note in
                    let type = note.object as? String ?? ""
                    self?.notifyListeners("shortcutAction", data: ["type": type])
                }
            }
            call.resolve(["ok": true])
        }
    }

    @objc func consumeShortcut(_ call: CAPPluginCall) {
        let type = UserDefaults.standard.string(forKey: "pomo.pendingShortcut") ?? ""
        if !type.isEmpty { UserDefaults.standard.removeObject(forKey: "pomo.pendingShortcut") }
        call.resolve(["type": type])
    }

    @objc func createShortcut(_ call: CAPPluginCall) {
        call.reject("iOS 不支持自定义图片作为主屏图标，请使用预置图标")
    }

    deinit {
        if let observer = shortcutObserver { NotificationCenter.default.removeObserver(observer) }
    }
}

// MARK: - iOS 26 Liquid Glass native tab bar
// Web 里的普通 DOM 无法直接调用 UIGlassEffect。这里仅托管少量固定原生区域；
// JS 负责把标签、选中态和主题同步过来，点击后再回传给 Web 路由。
@objc(NativeGlassPlugin)
public class NativeGlassPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "NativeGlassPlugin"
    public let jsName = "NativeGlass"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "support", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "showTabBar", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "updateTabBar", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "hideTabBar", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "showToast", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "hideToast", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "showHeader", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "hideHeader", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "syncSwitches", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "hideSwitches", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "presentSettings", returnType: CAPPluginReturnPromise)
    ]

    private weak var glassTabBar: PomoGlassTabBar?
    private weak var glassToast: PomoGlassToast?
    private weak var glassHeader: PomoGlassHeader?
    private var glassSwitches: [String: PomoNativeSwitch] = [:]

    @objc func support(_ call: CAPPluginCall) {
        let hasGlass: Bool = {
            if #available(iOS 26.0, *) { return true }
            return false
        }()
        call.resolve([
            "native": true,
            "glass": hasGlass,
            "toast": hasGlass,
            "header": hasGlass,
            "ios": true
        ])
    }

    @objc func showTabBar(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let webView = self.bridge?.webView else {
                call.reject("WebView 不可用")
                return
            }
            let bar = self.ensureTabBar(in: webView)
            bar.onSelect = { [weak self] id in
                self?.notifyListeners("tabSelect", data: ["id": id])
            }
            bar.onMenuRequest = { [weak self] sourceId, menu in
                self?.presentTabMenu(sourceId: sourceId, menu: menu)
            }
            bar.onMenuAction = { [weak self] id in
                self?.notifyListeners("tabSelect", data: ["id": id])
            }
            bar.apply(
                items: call.getArray("items") as? [[String: Any]] ?? [],
                selectedId: call.getString("selected"),
                dark: call.getBool("dark") ?? false,
                accent: call.getString("accent"),
                onAccent: call.getString("onAccent"),
                text: call.getString("text"),
                muted: call.getString("muted")
            )
            bar.isHidden = false
            bar.alpha = 1
            bar.setNeedsLayout()
            bar.layoutIfNeeded()
            call.resolve(["ok": true, "height": max(bar.bounds.height, 58)])
        }
    }

    @objc func updateTabBar(_ call: CAPPluginCall) {
        showTabBar(call)
    }

    @objc func hideTabBar(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let bar = self?.glassTabBar else {
                call.resolve(["ok": true])
                return
            }
            UIView.animate(withDuration: 0.18, animations: {
                bar.alpha = 0
            }, completion: { _ in
                bar.isHidden = true
            })
            call.resolve(["ok": true])
        }
    }

    @objc func showToast(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let webView = self.bridge?.webView else {
                call.reject("WebView 不可用")
                return
            }
            let text = call.getString("text") ?? ""
            let bottom = CGFloat(call.getInt("bottomInset") ?? 88)
            let duration = call.getDouble("duration") ?? 2.2
            let toast = self.ensureToast(in: webView)
            toast.show(text: text, dark: call.getBool("dark") ?? false,
                       bottomInset: bottom, duration: duration)
            call.resolve(["ok": true])
        }
    }

    @objc func hideToast(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            self?.glassToast?.dismiss()
            call.resolve(["ok": true])
        }
    }

    @objc func showHeader(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let webView = self.bridge?.webView else {
                call.reject("WebView 不可用")
                return
            }
            let header = self.ensureHeader(in: webView)
            header.onAction = { [weak self] id in
                self?.notifyListeners("headerAction", data: ["id": id])
            }
            header.apply(
                title: call.getString("title") ?? "专注一下",
                date: call.getString("date") ?? "",
                items: call.getArray("items") as? [[String: Any]] ?? [],
                dark: call.getBool("dark") ?? false,
                accent: call.getString("accent"),
                accent2: call.getString("accent2"),
                text: call.getString("text"),
                muted: call.getString("muted"),
                track: call.getString("track")
            )
            let top = CGFloat(call.getInt("top") ?? 58)
            let width = CGFloat(call.getInt("width") ?? Int(min(UIScreen.main.bounds.width - 32, 520)))
            let height = CGFloat(call.getInt("height") ?? 52)
            header.updateMetrics(top: top, width: width, height: max(42, height))
            header.isHidden = false
            UIView.animate(withDuration: 0.18) { header.alpha = 1 }
            call.resolve(["ok": true])
        }
    }

    @objc func hideHeader(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let header = self?.glassHeader else {
                call.resolve(["ok": true])
                return
            }
            UIView.animate(withDuration: 0.16, animations: {
                header.alpha = 0
            }, completion: { _ in
                header.isHidden = true
            })
            call.resolve(["ok": true])
        }
    }

    @objc func syncSwitches(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let webView = self.bridge?.webView else {
                call.reject("WebView 不可用")
                return
            }

            let items = call.getArray("switches") as? [[String: Any]] ?? []
            let accent = PomoGlassColor.parse(call.getString("accent")) ?? UIColor.systemPink
            var activeIds = Set<String>()

            for item in items {
                guard let id = item["id"] as? String, !id.isEmpty else { continue }
                activeIds.insert(id)

                let rect = CGRect(
                    x: PomoGlassShape.float(item["x"]),
                    y: PomoGlassShape.float(item["y"]),
                    width: max(1, PomoGlassShape.float(item["width"])),
                    height: max(1, PomoGlassShape.float(item["height"]))
                )
                let on = item["on"] as? Bool ?? false
                let enabled = item["enabled"] as? Bool ?? true

                let toggle: PomoNativeSwitch
                if let existing = self.glassSwitches[id] {
                    toggle = existing
                } else {
                    let created = PomoNativeSwitch()
                    created.switchId = id
                    created.addTarget(self, action: #selector(NativeGlassPlugin.nativeSwitchChanged(_:)), for: .valueChanged)
                    webView.addSubview(created)
                    self.glassSwitches[id] = created
                    toggle = created
                }

                toggle.switchId = id
                toggle.configure(on: on, enabled: enabled, accent: accent, webRect: rect)
            }

            for (id, toggle) in self.glassSwitches where !activeIds.contains(id) {
                toggle.removeFromSuperview()
                self.glassSwitches.removeValue(forKey: id)
            }

            call.resolve(["ok": true, "count": activeIds.count])
        }
    }

    @objc func hideSwitches(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            self?.glassSwitches.values.forEach { $0.removeFromSuperview() }
            self?.glassSwitches.removeAll()
            call.resolve(["ok": true])
        }
    }

    @objc private func nativeSwitchChanged(_ sender: PomoNativeSwitch) {
        guard let id = sender.switchId, !sender.isConfiguring else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        notifyListeners("switchChange", data: ["id": id, "on": sender.isOn])
    }

    @objc func presentSettings(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let presenter = self.bridge?.viewController else {
                call.reject("当前没有可展示设置页的窗口")
                return
            }
            let rawGroups = call.getArray("groups") ?? []
            let groups = rawGroups.compactMap { $0 as? [String: Any] }
            guard !groups.isEmpty else {
                call.reject("没有可展示的设置开关")
                return
            }
            let settings = PomoNativeSettingsViewController(groups: groups)
            settings.onToggle = { [weak self] id, isOn in
                UISelectionFeedbackGenerator().selectionChanged()
                self?.notifyListeners("switchChange", data: ["id": id, "on": isOn])
            }
            let nav = UINavigationController(rootViewController: settings)
            nav.modalPresentationStyle = .pageSheet
            nav.navigationBar.prefersLargeTitles = false
            if #available(iOS 15.0, *) {
                if let sheet = nav.sheetPresentationController {
                    sheet.detents = [.large()]
                    sheet.prefersGrabberVisible = true
                }
            }
            presenter.present(nav, animated: true)
            call.resolve(["ok": true])
        }
    }

    private func presentTabMenu(sourceId: String, menu: [[String: Any]]) {
        guard let root = bridge?.viewController, !menu.isEmpty else { return }

        let order = ["study": 0, "garden": 1, "shop": 2]
        let sortedMenu = menu.sorted { lhs, rhs in
            let li = order[lhs["id"] as? String ?? ""] ?? 99
            let ri = order[rhs["id"] as? String ?? ""] ?? 99
            return li < ri
        }

        let sheet = PomoGlassMenuViewController(items: sortedMenu)
        sheet.onSelect = { [weak self] id in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.notifyListeners("tabSelect", data: ["id": id])
        }
        sheet.modalPresentationStyle = .overFullScreen

        let presenter = topViewController(from: root) ?? root
        presenter.present(sheet, animated: true)
    }

    private func topViewController(from controller: UIViewController) -> UIViewController? {
        if let presented = controller.presentedViewController {
            return topViewController(from: presented)
        }
        if let nav = controller as? UINavigationController, let visible = nav.visibleViewController {
            return topViewController(from: visible)
        }
        if let tab = controller as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(from: selected)
        }
        return controller
    }

    private func ensureTabBar(in webView: WKWebView) -> PomoGlassTabBar {
        if let bar = glassTabBar { return bar }
        let bar = PomoGlassTabBar(frame: .zero)
        bar.translatesAutoresizingMaskIntoConstraints = false
        webView.addSubview(bar)
        bar.setContentHuggingPriority(.required, for: .vertical)
        bar.setContentCompressionResistancePriority(.required, for: .vertical)

        // iOS 26 的 UITabBar 会在自身 bounds 内绘制悬浮玻璃胶囊。
        // 这里必须给系统栏完整宽度，不能再手动叠加 12pt 边距、520pt 宽度和固定 64pt 高度，
        // 否则系统胶囊会被二次缩进并与内部图标度量冲突。
        let bottomAnchor: NSLayoutYAxisAnchor
        let bottomConstant: CGFloat
        if #available(iOS 26.0, *) {
            bottomAnchor = webView.safeAreaLayoutGuide.bottomAnchor
            bottomConstant = -6
        } else {
            bottomAnchor = webView.bottomAnchor
            bottomConstant = 0
        }

        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: webView.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: bottomAnchor, constant: bottomConstant)
        ])
        glassTabBar = bar
        return bar
    }

    private func ensureToast(in webView: WKWebView) -> PomoGlassToast {
        if let toast = glassToast { return toast }
        let toast = PomoGlassToast(frame: .zero)
        toast.translatesAutoresizingMaskIntoConstraints = false
        webView.addSubview(toast)
        let bottom = toast.bottomAnchor.constraint(equalTo: webView.safeAreaLayoutGuide.bottomAnchor, constant: -88)
        NSLayoutConstraint.activate([
            bottom,
            toast.centerXAnchor.constraint(equalTo: webView.centerXAnchor),
            toast.leadingAnchor.constraint(greaterThanOrEqualTo: webView.leadingAnchor, constant: 24),
            toast.trailingAnchor.constraint(lessThanOrEqualTo: webView.trailingAnchor, constant: -24)
        ])
        toast.bottomConstraint = bottom
        glassToast = toast
        return toast
    }

    private func ensureHeader(in webView: WKWebView) -> PomoGlassHeader {
        if let header = glassHeader { return header }
        let header = PomoGlassHeader(frame: .zero)
        header.translatesAutoresizingMaskIntoConstraints = false
        webView.addSubview(header)
        let top = header.topAnchor.constraint(equalTo: webView.topAnchor, constant: 58)
        let width = header.widthAnchor.constraint(equalToConstant: min(UIScreen.main.bounds.width - 32, 520))
        let height = header.heightAnchor.constraint(equalToConstant: 52)
        NSLayoutConstraint.activate([
            top,
            width,
            height,
            header.centerXAnchor.constraint(equalTo: webView.centerXAnchor),
            header.leadingAnchor.constraint(greaterThanOrEqualTo: webView.leadingAnchor, constant: 16),
            header.trailingAnchor.constraint(lessThanOrEqualTo: webView.trailingAnchor, constant: -16)
        ])
        header.topConstraint = top
        header.widthConstraint = width
        header.heightConstraint = height
        glassHeader = header
        return header
    }
}

private final class PomoGlassMenuViewController: UIViewController {
    struct Item {
        let id: String
        let title: String
        let emoji: String
    }

    var onSelect: ((String) -> Void)?

    private let items: [Item]
    private let dimButton = UIButton(type: .custom)
    private let cardView = UIView()
    private let effectView: UIVisualEffectView
    private let titleLabel = UILabel()
    private let stackView = UIStackView()

    init(items rawItems: [[String: Any]]) {
        items = rawItems.compactMap { raw in
            guard let id = raw["id"] as? String, !id.isEmpty else { return nil }
            let title = (raw["title"] as? String) ?? id
            let emoji = (raw["emoji"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return Item(id: id, title: title, emoji: emoji)
        }

        if #available(iOS 26.0, *) {
            let glass = UIGlassEffect(style: .regular)
            glass.isInteractive = true
            effectView = UIVisualEffectView(effect: glass)
        } else {
            effectView = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterialDark))
        }

        super.init(nibName: nil, bundle: nil)
        overrideUserInterfaceStyle = .dark
        modalPresentationStyle = .overFullScreen
        transitioningDelegate = self
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        dimButton.translatesAutoresizingMaskIntoConstraints = false
        dimButton.backgroundColor = UIColor.black.withAlphaComponent(0.24)
        dimButton.addTarget(self, action: #selector(dismissSelf), for: .touchUpInside)
        view.addSubview(dimButton)

        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.backgroundColor = .clear
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.28
        cardView.layer.shadowRadius = 24
        cardView.layer.shadowOffset = CGSize(width: 0, height: 12)
        view.addSubview(cardView)

        effectView.translatesAutoresizingMaskIntoConstraints = false
        PomoGlassShape.apply(effectView, radius: 30)
        cardView.addSubview(effectView)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "更多功能"
        titleLabel.textColor = UIColor.white.withAlphaComponent(0.72)
        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textAlignment = .center
        effectView.contentView.addSubview(titleLabel)

        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = 10
        stackView.alignment = .fill
        stackView.distribution = .fill
        effectView.contentView.addSubview(stackView)

        for (index, item) in items.enumerated() {
            stackView.addArrangedSubview(makeRow(item: item, index: index))
        }

        let cancelButton = UIButton(type: .custom)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        cancelButton.layer.cornerRadius = 18
        cancelButton.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        cancelButton.setTitle("取消", for: .normal)
        cancelButton.setTitleColor(UIColor.white.withAlphaComponent(0.82), for: .normal)
        cancelButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        cancelButton.addTarget(self, action: #selector(dismissSelf), for: .touchUpInside)
        stackView.addArrangedSubview(cancelButton)

        let width = cardView.widthAnchor.constraint(equalToConstant: min(view.bounds.width - 28, 420))
        width.priority = .required
        NSLayoutConstraint.activate([
            dimButton.topAnchor.constraint(equalTo: view.topAnchor),
            dimButton.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimButton.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dimButton.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            cardView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cardView.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 14),
            cardView.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -14),
            cardView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            width,

            effectView.topAnchor.constraint(equalTo: cardView.topAnchor),
            effectView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor),
            effectView.trailingAnchor.constraint(equalTo: cardView.trailingAnchor),
            effectView.bottomAnchor.constraint(equalTo: cardView.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: effectView.contentView.topAnchor, constant: 18),
            titleLabel.leadingAnchor.constraint(equalTo: effectView.contentView.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: effectView.contentView.trailingAnchor, constant: -20),

            stackView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 16),
            stackView.leadingAnchor.constraint(equalTo: effectView.contentView.leadingAnchor, constant: 14),
            stackView.trailingAnchor.constraint(equalTo: effectView.contentView.trailingAnchor, constant: -14),
            stackView.bottomAnchor.constraint(equalTo: effectView.contentView.bottomAnchor, constant: -14)
        ])
    }

    fileprivate func setMenuPresentedState(_ presented: Bool) {
        dimButton.alpha = presented ? 1 : 0
        if presented {
            cardView.transform = .identity
        } else {
            let offset = cardView.bounds.height + view.safeAreaInsets.bottom + 24
            cardView.transform = CGAffineTransform(translationX: 0, y: offset)
        }
    }

    private func makeRow(item: Item, index: Int) -> UIButton {
        let button = UIButton(type: .custom)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(equalToConstant: 58).isActive = true
        button.layer.cornerRadius = 20
        button.backgroundColor = UIColor.white.withAlphaComponent(0.09)
        button.tag = index
        button.addTarget(self, action: #selector(rowTapped(_:)), for: .touchUpInside)

        let emojiLabel = UILabel()
        emojiLabel.translatesAutoresizingMaskIntoConstraints = false
        emojiLabel.text = item.emoji
        emojiLabel.font = .systemFont(ofSize: 25)
        emojiLabel.textAlignment = .center

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = item.title
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 19, weight: .semibold)

        button.addSubview(emojiLabel)
        button.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            emojiLabel.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 22),
            emojiLabel.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            emojiLabel.widthAnchor.constraint(equalToConstant: 34),

            titleLabel.leadingAnchor.constraint(equalTo: emojiLabel.trailingAnchor, constant: 14),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: button.trailingAnchor, constant: -18),
            titleLabel.centerYAnchor.constraint(equalTo: button.centerYAnchor)
        ])
        return button
    }

    @objc private func rowTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < items.count else {
            dismissSelf()
            return
        }
        let id = items[sender.tag].id
        dismiss(animated: true) { [weak self] in
            self?.onSelect?(id)
        }
    }

    @objc private func dismissSelf() {
        dismiss(animated: true)
    }
}

extension PomoGlassMenuViewController: UIViewControllerTransitioningDelegate, UIViewControllerAnimatedTransitioning {
    func animationController(
        forPresented presented: UIViewController,
        presenting: UIViewController,
        source: UIViewController
    ) -> UIViewControllerAnimatedTransitioning? {
        self
    }

    func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        self
    }

    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval {
        let isPresenting = transitionContext?.viewController(forKey: .to) === self
        return isPresenting ? 0.42 : 0.26
    }

    func animateTransition(using transitionContext: UIViewControllerContextTransitioning) {
        let isPresenting = transitionContext.viewController(forKey: .to) === self
        let container = transitionContext.containerView

        if isPresenting {
            guard let toView = transitionContext.view(forKey: .to) else {
                transitionContext.completeTransition(false)
                return
            }
            container.addSubview(toView)
            toView.frame = container.bounds
            toView.layoutIfNeeded()
            setMenuPresentedState(false)

            UIView.animate(
                withDuration: transitionDuration(using: transitionContext),
                delay: 0,
                usingSpringWithDamping: 0.9,
                initialSpringVelocity: 0.35,
                options: [.curveEaseOut, .allowUserInteraction]
            ) {
                self.setMenuPresentedState(true)
            } completion: { finished in
                transitionContext.completeTransition(finished && !transitionContext.transitionWasCancelled)
            }
        } else {
            guard let fromView = transitionContext.view(forKey: .from) else {
                transitionContext.completeTransition(false)
                return
            }

            UIView.animate(
                withDuration: transitionDuration(using: transitionContext),
                delay: 0,
                options: [.curveEaseIn, .allowUserInteraction]
            ) {
                self.setMenuPresentedState(false)
            } completion: { finished in
                fromView.removeFromSuperview()
                transitionContext.completeTransition(finished && !transitionContext.transitionWasCancelled)
            }
        }
    }
}

private final class PomoNativeSettingsViewController: UITableViewController {
    var onToggle: ((String, Bool) -> Void)?

    private struct Item {
        let id: String
        let title: String
        let detail: String
        let isOn: Bool
        let enabled: Bool
    }

    private struct Group {
        let title: String
        let items: [Item]
    }

    private let groups: [Group]

    init(groups rawGroups: [[String: Any]]) {
        groups = rawGroups.compactMap { rawGroup in
            let title = (rawGroup["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "设置"
            let rawItems = rawGroup["items"] as? [[String: Any]] ?? []
            let items = rawItems.compactMap { raw -> Item? in
                guard let id = raw["id"] as? String, !id.isEmpty else { return nil }
                let title = (raw["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !title.isEmpty else { return nil }
                return Item(
                    id: id,
                    title: title,
                    detail: (raw["detail"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                    isOn: raw["on"] as? Bool ?? false,
                    enabled: raw["enabled"] as? Bool ?? true
                )
            }
            return items.isEmpty ? nil : Group(title: title, items: items)
        }
        super.init(style: .insetGrouped)
        title = "原生设置开关"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(doneTapped)
        )
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 54
    }

    @objc private func doneTapped() {
        dismiss(animated: true)
    }

    override func numberOfSections(in tableView: UITableView) -> Int { groups.count }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        groups[section].items.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        groups[section].title
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        if section == groups.count - 1 {
            return "开关由系统 UISwitch 渲染并在原生滚动页中托管；选择后会立即写回原设置。"
        }
        return nil
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let item = groups[indexPath.section].items[indexPath.row]
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.selectionStyle = .none
        cell.textLabel?.text = item.title
        cell.textLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        cell.textLabel?.numberOfLines = 0
        cell.detailTextLabel?.text = item.detail
        cell.detailTextLabel?.font = .systemFont(ofSize: 12.5)
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.detailTextLabel?.numberOfLines = 0

        let toggle = UISwitch()
        toggle.isOn = item.isOn
        toggle.isEnabled = item.enabled
        toggle.onTintColor = UIColor.systemPink
        toggle.accessibilityIdentifier = item.id
        toggle.addTarget(self, action: #selector(switchChanged(_:)), for: .valueChanged)
        cell.accessoryView = toggle
        return cell
    }

    @objc private func switchChanged(_ sender: UISwitch) {
        guard let id = sender.accessibilityIdentifier else { return }
        onToggle?(id, sender.isOn)
    }
}

private final class PomoGlassHeader: UIView {
    var onAction: ((String) -> Void)?
    var topConstraint: NSLayoutConstraint?
    var widthConstraint: NSLayoutConstraint?
    var heightConstraint: NSLayoutConstraint?

    private let effectView: UIVisualEffectView
    private let logoWrap = UIView()
    private let logoLabel = UILabel()
    private let logoGradient = CAGradientLayer()
    private let titleTextLabel = UILabel()
    private let dateLabel = UILabel()
    private let textStack = UIStackView()
    private let rightStack = UIStackView()
    private var itemIds: [String] = []
    private var itemControls: [PomoHeaderControl] = []
    private var accent: UIColor = .systemOrange
    private var accent2: UIColor = .systemRed
    private var textColor: UIColor = .label
    private var mutedColor: UIColor = .secondaryLabel
    private var trackColor: UIColor = UIColor.white.withAlphaComponent(0.12)

    override init(frame: CGRect) {
        let effect: UIVisualEffect
        if #available(iOS 26.0, *) {
            let glass = UIGlassEffect(style: .regular)
            glass.isInteractive = false
            effect = glass
        } else {
            effect = UIBlurEffect(style: .systemChromeMaterial)
        }
        effectView = UIVisualEffectView(effect: effect)
        super.init(frame: frame)
        alpha = 0
        backgroundColor = .clear
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.14
        layer.shadowRadius = 16
        layer.shadowOffset = CGSize(width: 0, height: 8)

        effectView.translatesAutoresizingMaskIntoConstraints = false
        PomoGlassShape.apply(effectView, radius: 26)
        addSubview(effectView)

        logoWrap.translatesAutoresizingMaskIntoConstraints = false
        logoGradient.cornerRadius = 13
        logoGradient.startPoint = CGPoint(x: 0, y: 0)
        logoGradient.endPoint = CGPoint(x: 1, y: 1)
        logoWrap.layer.addSublayer(logoGradient)
        logoLabel.translatesAutoresizingMaskIntoConstraints = false
        logoLabel.text = "🍅"
        logoLabel.font = .systemFont(ofSize: 19)
        logoLabel.textAlignment = .center
        logoWrap.addSubview(logoLabel)

        titleTextLabel.font = .systemFont(ofSize: 17, weight: .heavy)
        titleTextLabel.textColor = textColor
        titleTextLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        dateLabel.font = .systemFont(ofSize: 10.5, weight: .medium)
        dateLabel.textColor = mutedColor
        dateLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 1
        textStack.alignment = .leading
        textStack.addArrangedSubview(titleTextLabel)
        textStack.addArrangedSubview(dateLabel)

        rightStack.translatesAutoresizingMaskIntoConstraints = false
        rightStack.axis = .horizontal
        rightStack.spacing = 7
        rightStack.alignment = .center

        let content = effectView.contentView
        content.addSubview(logoWrap)
        content.addSubview(textStack)
        content.addSubview(rightStack)

        NSLayoutConstraint.activate([
            effectView.topAnchor.constraint(equalTo: topAnchor),
            effectView.bottomAnchor.constraint(equalTo: bottomAnchor),
            effectView.leadingAnchor.constraint(equalTo: leadingAnchor),
            effectView.trailingAnchor.constraint(equalTo: trailingAnchor),

            logoWrap.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 9),
            logoWrap.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            logoWrap.widthAnchor.constraint(equalToConstant: 38),
            logoWrap.heightAnchor.constraint(equalToConstant: 38),
            logoLabel.centerXAnchor.constraint(equalTo: logoWrap.centerXAnchor),
            logoLabel.centerYAnchor.constraint(equalTo: logoWrap.centerYAnchor),

            textStack.leadingAnchor.constraint(equalTo: logoWrap.trailingAnchor, constant: 9),
            textStack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: rightStack.leadingAnchor, constant: -8),

            rightStack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -9),
            rightStack.centerYAnchor.constraint(equalTo: content.centerYAnchor)
        ])

        let logoTap = UITapGestureRecognizer(target: self, action: #selector(logoTapped))
        logoWrap.isUserInteractionEnabled = true
        logoWrap.addGestureRecognizer(logoTap)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        logoGradient.frame = logoWrap.bounds
    }

    func updateMetrics(top: CGFloat, width: CGFloat, height: CGFloat) {
        topConstraint?.constant = top
        widthConstraint?.constant = width
        heightConstraint?.constant = height
        layoutIfNeeded()
    }

    func apply(title: String, date: String, items: [[String: Any]], dark: Bool,
               accent: String?, accent2: String?, text: String?, muted: String?, track: String?) {
        overrideUserInterfaceStyle = dark ? .dark : .light
        titleTextLabel.text = title
        dateLabel.text = date
        dateLabel.isHidden = date.isEmpty
        self.accent = PomoGlassColor.parse(accent) ?? .systemOrange
        self.accent2 = PomoGlassColor.parse(accent2) ?? .systemRed
        textColor = PomoGlassColor.parse(text) ?? .label
        mutedColor = PomoGlassColor.parse(muted) ?? .secondaryLabel
        trackColor = PomoGlassColor.parse(track) ?? UIColor.white.withAlphaComponent(dark ? 0.10 : 0.42)
        titleTextLabel.textColor = textColor
        dateLabel.textColor = mutedColor
        logoGradient.colors = [self.accent.cgColor, self.accent2.cgColor]

        let ids = items.compactMap { $0["id"] as? String }
        if ids != itemIds || itemControls.count != items.count {
            itemIds = ids
            itemControls.forEach { $0.removeFromSuperview() }
            itemControls.removeAll()
            items.forEach { item in
                let control = PomoHeaderControl()
                control.addTarget(self, action: #selector(itemTapped(_:)), for: .touchUpInside)
                rightStack.addArrangedSubview(control)
                itemControls.append(control)
            }
        }

        for (index, item) in items.enumerated() where index < itemControls.count {
            let control = itemControls[index]
            control.onMenuAction = { [weak self] actionId in
                UISelectionFeedbackGenerator().selectionChanged()
                self?.onAction?(actionId)
            }
            control.configure(
                item: item,
                menu: item["menu"] as? [[String: Any]],
                accent: self.accent,
                text: textColor,
                track: trackColor
            )
        }
    }

    @objc private func logoTapped() { onAction?("logo") }

    @objc private func itemTapped(_ sender: PomoHeaderControl) {
        if #available(iOS 14.0, *), sender.menu != nil { return }
        guard let id = sender.itemId else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        onAction?(id)
    }
}

private enum PomoGlassShape {
    static func float(_ value: Any?) -> CGFloat {
        if let number = value as? NSNumber { return CGFloat(number.doubleValue) }
        if let text = value as? String { return CGFloat(Double(text) ?? 0) }
        return 0
    }

    static func apply(_ effectView: UIVisualEffectView, radius: CGFloat) {
        if #available(iOS 26.0, *) {
            // UIGlassEffect 由 cornerConfiguration 决定外形；继续改 layer.cornerRadius
            // 和 layer.border 会在菜单收起等系统转场结束时闪出直角描边。
            effectView.cornerConfiguration = .corners(radius: .fixed(Double(radius)))
        } else {
            effectView.layer.cornerRadius = radius
            effectView.clipsToBounds = true
            effectView.layer.borderWidth = 0.5
            effectView.layer.borderColor = UIColor.white.withAlphaComponent(0.16).cgColor
        }
    }
}

private final class PomoNativeSwitch: UISwitch {
    var switchId: String?
    private(set) var isConfiguring = false

    func configure(on: Bool, enabled: Bool, accent: UIColor, webRect: CGRect) {
        isConfiguring = true
        if isOn != on { setOn(on, animated: false) }
        isEnabled = enabled
        onTintColor = accent
        isConfiguring = false

        // Web 设计稿开关是 44×26；系统 UISwitch 略大，等比缩放到原位置，避免挤压设置行。
        let natural = intrinsicContentSize
        let scale = min(0.86, webRect.width / max(natural.width, 1), webRect.height / max(natural.height, 1))
        transform = CGAffineTransform(scaleX: scale, y: scale)
        center = CGPoint(x: webRect.midX, y: webRect.midY)
        alpha = enabled ? 1 : 0.45
        isHidden = false
    }
}

private enum PomoGlassImage {
    private static let cache = NSCache<NSString, UIImage>()

    static func emoji(_ value: String?, pointSize: CGFloat) -> UIImage? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        let key = "\(value)|\(Int(pointSize * 10))" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        let side = ceil(pointSize * 1.35)
        let size = CGSize(width: side, height: side)
        let label = UILabel(frame: CGRect(origin: .zero, size: size))
        label.font = .systemFont(ofSize: pointSize)
        label.text = value
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.75
        label.backgroundColor = .clear

        let image = UIGraphicsImageRenderer(size: size).image { _ in
            label.drawHierarchy(in: label.bounds, afterScreenUpdates: true)
        }.withRenderingMode(.alwaysOriginal)
        cache.setObject(image, forKey: key)
        return image
    }
}

private final class PomoHeaderControl: UIButton {
    var itemId: String?
    var onMenuAction: ((String) -> Void)?
    private let emojiLabel = UILabel()
    private let valueLabel = UILabel()
    private let symbolImageView = UIImageView()
    private let stack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        accessibilityTraits = .button
        widthAnchor.constraint(greaterThanOrEqualToConstant: 38).isActive = true
        heightAnchor.constraint(equalToConstant: 38).isActive = true

        if #available(iOS 26.0, *) {
            backgroundColor = .clear
        } else {
            layer.cornerRadius = 15
            layer.masksToBounds = true
            stack.translatesAutoresizingMaskIntoConstraints = false
            stack.axis = .horizontal
            stack.spacing = 4
            stack.alignment = .center
            stack.isUserInteractionEnabled = false
            addSubview(stack)

            emojiLabel.font = .systemFont(ofSize: 14)
            valueLabel.font = .systemFont(ofSize: 13, weight: .heavy)
            symbolImageView.contentMode = .scaleAspectFit
            symbolImageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 16.5, weight: .semibold)
            stack.addArrangedSubview(emojiLabel)
            stack.addArrangedSubview(valueLabel)
            stack.addArrangedSubview(symbolImageView)

            NSLayoutConstraint.activate([
                stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
                stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
                stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 11),
                stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -11)
            ])
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(item: [String: Any], menu rawMenu: [[String: Any]]?, accent: UIColor, text: UIColor, track: UIColor) {
        itemId = item["id"] as? String
        let kind = item["kind"] as? String ?? "action"
        let icon = item["icon"] as? String ?? ""
        let value = item["value"] as? String ?? ""
        let symbol = item["symbol"] as? String ?? ""
        let fallback = item["fallback"] as? String ?? ""

        if #available(iOS 26.0, *) {
            // 顶栏外层已经是一整块 UIGlassEffect，按钮不再叠加第二层玻璃。
            var config = UIButton.Configuration.plain()
            config.cornerStyle = .capsule
            config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 11, bottom: 8, trailing: 11)
            config.baseForegroundColor = text
            var background = UIBackgroundConfiguration.clear()
            background.cornerRadius = 15
            background.backgroundColor = .clear
            config.background = background

            if kind == "coin" {
                config.image = PomoGlassImage.emoji(icon.isEmpty ? "🍅" : icon, pointSize: 14)
                config.imagePadding = 4
                config.title = value
                config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                    var outgoing = incoming
                    outgoing.font = .systemFont(ofSize: 13, weight: .heavy)
                    outgoing.foregroundColor = accent
                    return outgoing
                }
                accessibilityLabel = "番茄账本 \(value)"
            } else if !symbol.isEmpty, let image = UIImage(systemName: symbol) {
                config.image = image
                config.title = nil
                config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 16.5, weight: .semibold)
                accessibilityLabel = fallback
            } else {
                config.image = PomoGlassImage.emoji(fallback.isEmpty ? "•" : fallback, pointSize: 15)
                config.title = nil
                accessibilityLabel = fallback
            }
            configuration = config
            tintColor = text
        } else {
            backgroundColor = track
            emojiLabel.isHidden = true
            valueLabel.isHidden = true
            symbolImageView.isHidden = true
            symbolImageView.image = nil

            if kind == "coin" {
                emojiLabel.text = icon.isEmpty ? "🍅" : icon
                valueLabel.text = value
                valueLabel.textColor = accent
                emojiLabel.isHidden = false
                valueLabel.isHidden = false
            } else if let image = UIImage(systemName: symbol) {
                symbolImageView.image = image
                symbolImageView.tintColor = text
                symbolImageView.isHidden = false
            } else {
                emojiLabel.text = fallback.isEmpty ? "•" : fallback
                emojiLabel.textColor = text
                emojiLabel.isHidden = false
            }
        }

        configureMenu(rawMenu)
    }

    private func configureMenu(_ rawMenu: [[String: Any]]?) {
        if #available(iOS 14.0, *) {
            let actions: [UIAction] = (rawMenu ?? []).compactMap { entry in
                guard let actionId = entry["id"] as? String else { return nil }
                let title = entry["title"] as? String ?? actionId
                var image: UIImage?
                if let emoji = entry["emoji"] as? String {
                    image = PomoGlassImage.emoji(emoji, pointSize: 17)
                } else if let symbol = entry["symbol"] as? String {
                    image = UIImage(systemName: symbol)
                }
                return UIAction(title: title, image: image) { [weak self] _ in
                    self?.onMenuAction?(actionId)
                }
            }

            if actions.isEmpty {
                menu = nil
                showsMenuAsPrimaryAction = false
            } else {
                menu = UIMenu(title: "", children: actions)
                showsMenuAsPrimaryAction = true
            }
        }
    }
}

private final class PomoGlassToast: UIView {
    var bottomConstraint: NSLayoutConstraint?
    private let effectView: UIVisualEffectView
    private let label = UILabel()
    private var hideWorkItem: DispatchWorkItem?

    override init(frame: CGRect) {
        let effect: UIVisualEffect
        if #available(iOS 26.0, *) {
            effect = UIGlassEffect(style: .regular)
        } else {
            effect = UIBlurEffect(style: .systemChromeMaterial)
        }
        effectView = UIVisualEffectView(effect: effect)
        super.init(frame: frame)
        isUserInteractionEnabled = false
        alpha = 0

        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.18
        layer.shadowRadius = 16
        layer.shadowOffset = CGSize(width: 0, height: 8)

        effectView.translatesAutoresizingMaskIntoConstraints = false
        PomoGlassShape.apply(effectView, radius: 20)
        addSubview(effectView)

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12.5, weight: .semibold)
        label.textAlignment = .center
        label.numberOfLines = 2
        effectView.contentView.addSubview(label)

        NSLayoutConstraint.activate([
            effectView.topAnchor.constraint(equalTo: topAnchor),
            effectView.bottomAnchor.constraint(equalTo: bottomAnchor),
            effectView.leadingAnchor.constraint(equalTo: leadingAnchor),
            effectView.trailingAnchor.constraint(equalTo: trailingAnchor),
            label.topAnchor.constraint(equalTo: effectView.contentView.topAnchor, constant: 10),
            label.bottomAnchor.constraint(equalTo: effectView.contentView.bottomAnchor, constant: -10),
            label.leadingAnchor.constraint(equalTo: effectView.contentView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: effectView.contentView.trailingAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(text: String, dark: Bool, bottomInset: CGFloat, duration: Double) {
        hideWorkItem?.cancel()
        overrideUserInterfaceStyle = dark ? .dark : .light
        label.text = text
        label.textColor = dark ? UIColor(white: 0.96, alpha: 1) : UIColor(white: 0.16, alpha: 1)
        bottomConstraint?.constant = -bottomInset
        layoutIfNeeded()

        transform = CGAffineTransform(translationX: 0, y: 10).scaledBy(x: 0.98, y: 0.98)
        UIView.animate(withDuration: 0.24, delay: 0, options: [.curveEaseOut]) {
            self.alpha = 1
            self.transform = .identity
        }

        let work = DispatchWorkItem { [weak self] in self?.dismiss() }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    func dismiss() {
        hideWorkItem?.cancel()
        UIView.animate(withDuration: 0.2, animations: {
            self.alpha = 0
            self.transform = CGAffineTransform(translationX: 0, y: 8)
        })
    }
}

private final class PomoGlassTabBar: UITabBar, UITabBarDelegate {
    var onSelect: ((String) -> Void)?
    var onMenuRequest: ((String, [[String: Any]]) -> Void)?
    var onMenuAction: ((String) -> Void)?

    private let nativeMenuButton = UIButton(type: .custom)
    private var tabIds: [String] = []
    private var menuIds = Set<String>()
    private var menusById: [String: [[String: Any]]] = [:]
    private var structureSignature = ""
    private var selectedTabId: String?
    private var menuTabId: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        itemPositioning = .automatic
        delegate = self

        nativeMenuButton.backgroundColor = .clear
        nativeMenuButton.isHidden = true
        nativeMenuButton.accessibilityLabel = "更多"
        addSubview(nativeMenuButton)

        // iOS 26 上不设置自定义背景、描边和阴影：
        // 系统 UITabBar 会自动呈现悬浮 Liquid Glass，并为选中项生成原生折射透镜。
        if #unavailable(iOS 26.0) {
            let appearance = UITabBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterial)
            appearance.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.72)
            standardAppearance = appearance
            if #available(iOS 15.0, *) {
                scrollEdgeAppearance = appearance
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(items: [[String: Any]], selectedId: String?, dark: Bool,
               accent: String?, onAccent: String?, text: String?, muted: String?) {
        overrideUserInterfaceStyle = dark ? .dark : .light
        tintColor = PomoGlassColor.parse(accent) ?? .systemBlue
        unselectedItemTintColor = PomoGlassColor.parse(muted)
            ?? UIColor.label.withAlphaComponent(0.52)
        selectedTabId = selectedId

        let ids = items.compactMap { $0["id"] as? String }
        menuIds.removeAll()
        menusById.removeAll()
        for item in items {
            if let id = item["id"] as? String,
               let menu = item["menu"] as? [[String: Any]],
               !menu.isEmpty {
                menuIds.insert(id)
                menusById[id] = menu
            }
        }
        let signature = items.map { item in
            let id = item["id"] as? String ?? ""
            let label = item["label"] as? String ?? ""
            let icon = item["icon"] as? String ?? ""
            let menuCount = (item["menu"] as? [[String: Any]])?.count ?? 0
            return "\(id)|\(label)|\(icon)|\(menuCount)"
        }.joined(separator: ";")

        if ids != tabIds || signature != structureSignature || self.items?.count != items.count {
            tabIds = ids
            structureSignature = signature

            let tabItems: [UITabBarItem] = items.enumerated().compactMap { index, raw in
                guard let id = raw["id"] as? String else { return nil }
                let title = raw["label"] as? String ?? id
                let image = PomoGlassImage.emoji(raw["icon"] as? String, pointSize: 21)?
                    .withRenderingMode(.alwaysOriginal)
                let tabItem = UITabBarItem(title: title, image: image, tag: index)
                return tabItem
            }
            setItems(tabItems, animated: false)
        }

        var selectedIndex = ids.firstIndex(of: selectedId ?? "")
        for (index, raw) in items.enumerated() where raw["selected"] as? Bool == true {
            selectedIndex = index
            break
        }

        if let selectedIndex, let tabItems = self.items,
           selectedIndex >= 0, selectedIndex < tabItems.count,
           selectedItem != tabItems[selectedIndex] {
            selectedItem = tabItems[selectedIndex]
        }

        menuTabId = ids.first(where: { menuIds.contains($0) })
        configureNativeMenu()
        setNeedsLayout()
        layoutIfNeeded()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        positionNativeMenuButton()
    }

    private func configureNativeMenu() {
        // 不覆盖系统 UITabBar 的点击区域。「更多」由 tabBar(_:didSelect:)
        // 直接弹出系统 ActionSheet，避免透明按钮坐标与 iOS 26 私有层级不一致。
        nativeMenuButton.isHidden = true
    }

    @available(iOS 14.0, *)
    private func configureNativeMenuIOS14() {
        guard let menuId = menuTabId,
              let rawItems = menusById[menuId],
              !rawItems.isEmpty else {
            nativeMenuButton.isHidden = true
            nativeMenuButton.menu = nil
            return
        }

        let actions: [UIAction] = rawItems.compactMap { raw in
            guard let id = raw["id"] as? String, !id.isEmpty,
                  let title = raw["title"] as? String, !title.isEmpty else { return nil }

            let image: UIImage?
            if let emoji = raw["emoji"] as? String, !emoji.isEmpty {
                image = PomoGlassImage.emoji(emoji, pointSize: 20)
            } else if let symbol = raw["symbol"] as? String, !symbol.isEmpty {
                image = UIImage(systemName: symbol)?
                    .withConfiguration(UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold))
            } else {
                image = nil
            }

            return UIAction(title: title, image: image) { [weak self] _ in
                UISelectionFeedbackGenerator().selectionChanged()
                self?.onMenuAction?(id)
            }
        }

        guard !actions.isEmpty else {
            nativeMenuButton.isHidden = true
            nativeMenuButton.menu = nil
            return
        }

        nativeMenuButton.showsMenuAsPrimaryAction = true
        nativeMenuButton.menu = UIMenu(title: "", children: actions)
        nativeMenuButton.accessibilityLabel = "更多功能"
        nativeMenuButton.isHidden = false
        positionNativeMenuButton()
    }

    private func positionNativeMenuButton() {
        guard !nativeMenuButton.isHidden,
              let menuId = menuTabId,
              let menuIndex = tabIds.firstIndex(of: menuId) else { return }

        let controls = tabControlViews()
        let targetControl: UIView?
        if menuIndex < controls.count {
            targetControl = controls[menuIndex]
        } else {
            // 信息架构固定为「更多」在最右；iOS 26 私有层级变化时用最右侧控件兜底。
            targetControl = controls.max(by: { $0.frame.midX < $1.frame.midX })
        }

        if let targetControl {
            nativeMenuButton.frame = convert(targetControl.bounds, from: targetControl)
        } else {
            let count = max(tabIds.count, 1)
            let width = bounds.width / CGFloat(count)
            nativeMenuButton.frame = CGRect(
                x: width * CGFloat(menuIndex),
                y: 0,
                width: width,
                height: bounds.height
            )
        }
        bringSubviewToFront(nativeMenuButton)
    }

    func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        guard item.tag >= 0, item.tag < tabIds.count else { return }
        let id = tabIds[item.tag]
        UISelectionFeedbackGenerator().selectionChanged()

        if menuIds.contains(id) {
            // 系统独立 UITabBar 没有公开的点按下拉菜单 API；用 UIKit action sheet
            // 承接原生「更多」入口，避免回退成 Web 弹层。菜单关闭后恢复当前真实页面选中态。
            onMenuRequest?(id, menusById[id] ?? [])
            let restoreIndex = tabIds.firstIndex(of: selectedTabId ?? "")
            if let restoreIndex, let tabItems = self.items,
               restoreIndex >= 0, restoreIndex < tabItems.count {
                DispatchQueue.main.async { [weak self] in
                    self?.selectedItem = tabItems[restoreIndex]
                }
            }
            return
        }

        selectedTabId = id
        onSelect?(id)
    }

    func menuAnchorRect(forId targetId: String) -> CGRect {
        layoutIfNeeded()

        guard let targetIndex = tabIds.firstIndex(of: targetId) else {
            return CGRect(x: bounds.midX, y: 0, width: 0, height: bounds.height)
        }

        let controls = tabControlViews()
        if targetId == menuTabId || targetIndex == tabIds.count - 1 {
            if let rightmost = controls.max(by: {
                convert($0.frame, to: self).midX < convert($1.frame, to: self).midX
            }) {
                return convert(rightmost.bounds, from: rightmost)
            }
        }

        if targetIndex < controls.count {
            let control = controls[targetIndex]
            return convert(control.bounds, from: control)
        }

        let count = max(tabIds.count, 1)
        let itemWidth = bounds.width / CGFloat(count)
        return CGRect(
            x: itemWidth * (CGFloat(targetIndex) + 0.5),
            y: 0,
            width: 0,
            height: bounds.height
        )
    }

    private func tabControlViews() -> [UIView] {
        func isTabControl(_ view: UIView) -> Bool {
            view !== nativeMenuButton
                && view is UIControl
                && view.bounds.width >= 44
                && view.bounds.height >= 28
                && view.alpha > 0.05
                && !view.isHidden
        }

        let direct = subviews.filter(isTabControl)
        if direct.count >= tabIds.count {
            return direct.sorted { $0.frame.minX < $1.frame.minX }
        }

        var recursive: [UIView] = []
        func walk(_ view: UIView) {
            for child in view.subviews {
                if isTabControl(child) { recursive.append(child) }
                walk(child)
            }
        }
        walk(self)
        return recursive.sorted {
            convert($0.frame, to: self).minX < convert($1.frame, to: self).minX
        }
    }
}

private final class PomoTabMenuPopoverDelegate: NSObject, UIPopoverPresentationControllerDelegate {
    static let shared = PomoTabMenuPopoverDelegate()

    func adaptivePresentationStyle(
        for controller: UIPresentationController,
        traitCollection: UITraitCollection
    ) -> UIModalPresentationStyle {
        .none
    }
}

private final class PomoTabMenuViewController: UITableViewController {
    struct Item {
        let id: String
        let title: String
        let emoji: String?
        let symbol: String?
    }

    var onSelect: ((String) -> Void)?
    private let items: [Item]

    init(items rawItems: [[String: Any]]) {
        items = rawItems.compactMap { raw in
            guard let id = raw["id"] as? String, !id.isEmpty,
                  let title = raw["title"] as? String, !title.isEmpty else { return nil }
            return Item(
                id: id,
                title: title,
                emoji: raw["emoji"] as? String,
                symbol: raw["symbol"] as? String
            )
        }
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.isScrollEnabled = false
        tableView.backgroundColor = .clear
        tableView.rowHeight = 54
        tableView.sectionHeaderHeight = 10
        tableView.sectionFooterHeight = 0
        preferredContentSize = CGSize(width: 252, height: 224)

        let header = UILabel(frame: CGRect(x: 0, y: 0, width: 252, height: 42))
        header.text = "更多功能"
        header.textAlignment = .center
        header.font = .systemFont(ofSize: 15, weight: .semibold)
        header.textColor = .secondaryLabel
        tableView.tableHeaderView = header
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let height = tableView.contentSize.height
        if height > 0 {
            preferredContentSize = CGSize(width: 252, height: height)
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: "PomoTabMenuItem")
        let item = items[indexPath.row]

        cell.textLabel?.text = item.title
        cell.textLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        cell.textLabel?.textColor = .label

        if let emoji = item.emoji, !emoji.isEmpty {
            cell.imageView?.image = PomoGlassImage.emoji(emoji, pointSize: 21)
        } else if let symbol = item.symbol, !symbol.isEmpty {
            cell.imageView?.image = UIImage(systemName: symbol)?
                .withConfiguration(UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold))
        }

        cell.selectionStyle = .default
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let id = items[indexPath.row].id
        dismiss(animated: true) { [weak self] in
            self?.onSelect?(id)
        }
    }
}

private final class PomoGlassTabButton: UIButton {
    var itemId: String?
    var onMenuAction: ((String) -> Void)?
    private let pill = UIView()
    private let iconLabel = UILabel()
    private let titleTextLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false

        if #available(iOS 26.0, *) {
            backgroundColor = .clear
        } else {
            pill.translatesAutoresizingMaskIntoConstraints = false
            pill.layer.cornerRadius = 18
            pill.isUserInteractionEnabled = false
            addSubview(pill)

            iconLabel.translatesAutoresizingMaskIntoConstraints = false
            iconLabel.font = .systemFont(ofSize: 21)
            iconLabel.textAlignment = .center
            addSubview(iconLabel)

            titleTextLabel.translatesAutoresizingMaskIntoConstraints = false
            titleTextLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
            titleTextLabel.textAlignment = .center
            addSubview(titleTextLabel)

            NSLayoutConstraint.activate([
                pill.topAnchor.constraint(equalTo: topAnchor, constant: 1),
                pill.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1),
                pill.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 1),
                pill.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -1),
                iconLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
                iconLabel.topAnchor.constraint(equalTo: topAnchor, constant: 5),
                titleTextLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
                titleTextLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5),
                titleTextLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
                titleTextLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2)
            ])
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(id: String, icon: String, title: String, selected: Bool,
                   menu rawMenu: [[String: Any]]?, accent: UIColor,
                   onAccent: UIColor, text: UIColor, muted: UIColor) {
        itemId = id

        if #available(iOS 26.0, *) {
            // 底部栏只保留外层一层玻璃；未选中按钮完全透明，选中项用实色胶囊强调。
            var config = UIButton.Configuration.plain()
            config.cornerStyle = .large
            config.imagePlacement = .top
            config.imagePadding = 3
            config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 3, bottom: 5, trailing: 3)
            config.image = PomoGlassImage.emoji(icon, pointSize: 19)
            config.title = title
            config.baseForegroundColor = selected ? onAccent : muted

            var background = UIBackgroundConfiguration.clear()
            background.cornerRadius = 18
            background.backgroundColor = selected ? accent : .clear
            config.background = background

            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = .systemFont(ofSize: 10.5, weight: .semibold)
                outgoing.foregroundColor = selected ? onAccent : muted
                return outgoing
            }
            configuration = config
            transform = selected ? CGAffineTransform(translationX: 0, y: -0.5) : .identity
        } else {
            iconLabel.text = icon
            titleTextLabel.text = title
            pill.backgroundColor = selected ? accent : .clear
            iconLabel.textColor = selected ? onAccent : muted
            titleTextLabel.textColor = selected ? onAccent : muted
            titleTextLabel.adjustsFontSizeToFitWidth = true
            titleTextLabel.minimumScaleFactor = 0.75
            transform = selected ? CGAffineTransform(translationX: 0, y: -0.5) : .identity
        }

        if #available(iOS 14.0, *) {
            let actions: [UIAction] = (rawMenu ?? []).compactMap { entry in
                guard let actionId = entry["id"] as? String else { return nil }
                let actionTitle = entry["title"] as? String ?? actionId
                var image: UIImage?
                if let emoji = entry["emoji"] as? String {
                    image = PomoGlassImage.emoji(emoji, pointSize: 17)
                } else if let symbol = entry["symbol"] as? String {
                    image = UIImage(systemName: symbol)
                }
                return UIAction(title: actionTitle, image: image) { [weak self] _ in
                    self?.onMenuAction?(actionId)
                }
            }
            if actions.isEmpty {
                menu = nil
                showsMenuAsPrimaryAction = false
            } else {
                menu = UIMenu(title: "", children: actions)
                showsMenuAsPrimaryAction = true
            }
        }
    }
}

private enum PomoGlassColor {
    static func parse(_ value: String?) -> UIColor? {
        guard var s = value?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        if s.hasPrefix("#") {
            s.removeFirst()
            var n: UInt64 = 0
            Scanner(string: s).scanHexInt64(&n)
            let r, g, b, a: CGFloat
            if s.count == 8 {
                r = CGFloat((n >> 24) & 0xff) / 255
                g = CGFloat((n >> 16) & 0xff) / 255
                b = CGFloat((n >> 8) & 0xff) / 255
                a = CGFloat(n & 0xff) / 255
            } else {
                r = CGFloat((n >> 16) & 0xff) / 255
                g = CGFloat((n >> 8) & 0xff) / 255
                b = CGFloat(n & 0xff) / 255
                a = 1
            }
            return UIColor(red: r, green: g, blue: b, alpha: a)
        }

        let lower = s.lowercased()
        guard lower.hasPrefix("rgb") else { return nil }
        let nums = lower.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted)
            .compactMap { Double($0) }
        guard nums.count >= 3 else { return nil }
        return UIColor(
            red: CGFloat(nums[0] / 255),
            green: CGFloat(nums[1] / 255),
            blue: CGFloat(nums[2] / 255),
            alpha: nums.count >= 4 ? CGFloat(nums[3]) : 1
        )
    }
}
