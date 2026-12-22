//
//  Setup.swift
//  Stats
//
//  Created by Serhiy Mytrovtsiy on 21/07/2022.
//  Using Swift 5.0.
//  Running on macOS 12.4.
//
//  Copyright © 2022 Serhiy Mytrovtsiy. All rights reserved.
//

import Cocoa
import Kit

private let setupSize: CGSize = CGSize(width: 700, height: 440)

internal class SetupWindow: NSWindow, NSWindowDelegate {
    internal var finishHandler: () -> Void = {}
    internal var onClose: (() -> Void)?
    
    private let view: SetupContainer = SetupContainer()
    private let vc: NSViewController = NSViewController(nibName: nil, bundle: nil)
    
    init() {
        self.vc.view = self.view
        
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: self.view.frame.width, height: self.view.frame.height),
            styleMask: [.closable, .titled],
            backing: .buffered,
            defer: true
        )
        
        self.contentViewController = self.vc
        self.animationBehavior = .default
        self.titlebarAppearsTransparent = true
        self.isReleasedWhenClosed = false
        self.delegate = self
        self.title = localizedString("Stats Setup")
        
        self.initialFirstResponder = self.view.initialResponder
        self.center()
        self.setIsVisible(false)
        
        let windowController = NSWindowController()
        windowController.window = self
        windowController.loadWindow()
    }
    
    internal func show() {
        self.setIsVisible(true)
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        self.orderFrontRegardless()
    }
    
    internal func hide() {
        self.close()
    }
    
    func windowWillClose(_ notification: Notification) {
        self.finishHandler()
        let onClose = self.onClose
        DispatchQueue.main.async {
            onClose?()
        }
    }
}

private class SetupContainer: NSStackView {
    private enum Step: Int, CaseIterable {
        case widgets, login
    }

    private let presets = SetupView_preset()
    private let login = SetupView_startAtLogin()
    private let main = NSView()
    private let progress = NSTextField(labelWithString: "")
    private let stepTitle = NSTextField(labelWithString: "")
    private let prevBtn = NSButton()
    private let nextBtn = NSButton()
    private var step: Step = .widgets

    fileprivate var initialResponder: NSButton? {
        self.step == .widgets ? self.presets.selectedButton : self.login.checkbox
    }

    init() {
        super.init(frame: NSRect(origin: .zero, size: setupSize))
        self.orientation = .vertical
        self.spacing = 0

        let divider = NSBox()
        divider.boxType = .separator
        let footer = self.footerView()
        self.addArrangedSubview(self.main)
        self.addArrangedSubview(divider)
        self.addArrangedSubview(footer)
        NSLayoutConstraint.activate([
            self.main.widthAnchor.constraint(equalTo: self.widthAnchor),
            divider.widthAnchor.constraint(equalTo: self.widthAnchor),
            footer.widthAnchor.constraint(equalTo: self.widthAnchor),
            footer.heightAnchor.constraint(equalToConstant: 64)
        ])

        self.show(.widgets)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func footerView() -> NSView {
        self.progress.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        self.stepTitle.textColor = .secondaryLabelColor
        self.prevBtn.title = localizedString("Previous")
        self.prevBtn.toolTip = localizedString("Previous page")
        self.prevBtn.action = #selector(self.prev)
        self.prevBtn.keyEquivalent = "\u{1b}"
        self.nextBtn.action = #selector(self.next)
        self.nextBtn.keyEquivalent = "\r"

        for button in [self.prevBtn, self.nextBtn] {
            button.target = self
            button.bezelStyle = .rounded
            button.controlSize = .large
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 88).isActive = true
        }

        let footer = NSStackView(views: [self.progress, self.stepTitle, NSView(), self.prevBtn, self.nextBtn])
        footer.alignment = .centerY
        footer.spacing = 10
        footer.edgeInsets = NSEdgeInsets(top: 0, left: 32, bottom: 0, right: 32)
        return footer
    }

    @objc private func prev() {
        self.show(.widgets)
    }

    @objc private func next() {
        if self.step == .widgets {
            self.show(.login)
        } else {
            (self.window as? SetupWindow)?.hide()
        }
    }

    private func show(_ step: Step) {
        self.step = step
        let last = step == .login
        self.progress.stringValue = "\((step.rawValue + 1).formatted()) / \(Step.allCases.count.formatted())"
        self.stepTitle.stringValue = last ? localizedString("Start at login") : localizedString("Select preset")
        self.prevBtn.isHidden = !last
        self.prevBtn.isEnabled = last
        self.nextBtn.title = last ? localizedString("Finish") : localizedString("Next")
        self.nextBtn.toolTip = last ? localizedString("Finish setup") : localizedString("Next page")

        if last {
            self.login.refresh()
        }
        let page: NSView = last ? self.login : self.presets
        self.main.subviews.forEach { $0.removeFromSuperview() }
        page.translatesAutoresizingMaskIntoConstraints = false
        self.main.addSubview(page)
        NSLayoutConstraint.activate([
            page.leadingAnchor.constraint(equalTo: self.main.leadingAnchor, constant: 32),
            page.trailingAnchor.constraint(equalTo: self.main.trailingAnchor, constant: -32),
            page.centerYAnchor.constraint(equalTo: self.main.centerYAnchor)
        ])

        if let window = self.window {
            window.recalculateKeyViewLoop()
            window.makeFirstResponder(self.initialResponder)
            NSAccessibility.post(element: window, notification: .layoutChanged)
        }
    }
}

private func widgetDescription(_ widget: SWidget) -> String {
    "\(localizedString(widget.module)): \(widget.type.name())"
}

@MainActor private func widgetPreview(_ widget: SWidget) -> NSImageView {
    // The cached PDF belongs to Settings too. Tint only the setup copy as the appearance changes.
    let image = widget.image
    let template = image.copy() as? NSImage
    // Tint text, not the entire graph: a template mask fills the chart's background too.
    template?.isTemplate = ![widget_t.lineChart, .barChart].contains(widget.type)
    let view = NSImageView(image: template ?? image)
    view.contentTintColor = .labelColor
    view.toolTip = widgetDescription(widget)
    view.setAccessibilityLabel(view.toolTip)
    view.widthAnchor.constraint(equalToConstant: image.size.width).isActive = true
    view.heightAnchor.constraint(equalToConstant: image.size.height).isActive = true
    return view
}

private class SetupView_preset: NSStackView {
    private let presets: [(name: String, items: [(module: ModuleType, widget: widget_t)])] = [
        (name: "Default", items: [
            (.CPU, .mini),
            (.RAM, .mini),
            (.disk, .mini),
            (.network, .speed),
            (.battery, .battery)
        ]),
        (name: "Basic", items: [
            (.CPU, .mini),
            (.RAM, .mini)
        ]),
        (name: "Recommended", items: [
            (.CPU, .mini),
            (.RAM, .barChart),
            (.disk, .barChart),
            (.network, .speed)
        ]),
        (name: "Extended", items: [
            (.CPU, .lineChart),
            (.GPU, .mini),
            (.RAM, .barChart),
            (.disk, .barChart),
            (.sensors, .label),
            (.network, .speed),
            (.battery, .battery)
        ])
    ]
    
    private let allModules: [ModuleType] = [.CPU, .GPU, .RAM, .disk, .sensors, .network, .battery, .bluetooth, .clock]
    private var radios: [NSButton] = []
    private var bars: [NSView] = []
    fileprivate var selectedButton: NSButton? { self.radios.first { $0.state == .on } }

    init() {
        super.init(frame: .zero)
        self.orientation = .vertical
        self.alignment = .leading
        self.spacing = 18

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.setAccessibilityElement(false)
        let title = NSTextField(wrappingLabelWithString: localizedString("Welcome to Stats"))
        title.font = .systemFont(ofSize: 24, weight: .semibold)
        let message = NSTextField(wrappingLabelWithString: localizedString("select_preset_message"))
        message.textColor = .secondaryLabelColor
        let text = NSStackView(views: [title, message])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 5
        let header = NSStackView(views: [icon, text])
        header.spacing = 14
        header.alignment = .centerY
        let options = self.content()
        self.addArrangedSubview(header)
        self.addArrangedSubview(options)
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 68),
            icon.heightAnchor.constraint(equalTo: icon.widthAnchor),
            header.widthAnchor.constraint(equalTo: self.widthAnchor),
            message.widthAnchor.constraint(equalTo: text.widthAnchor),
            options.widthAnchor.constraint(equalTo: self.widthAnchor)
        ])
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func content() -> NSView {
        // Sibling radio buttons with a common action form one native keyboard group.
        let options = NSGridView()
        options.columnSpacing = 16
        options.rowSpacing = 8
        options.yPlacement = .center
        options.setAccessibilityLabel(localizedString("Select preset"))

        for (i, preset) in self.presets.enumerated() {
            let widgets = preset.items.compactMap { item in
                modules.first { $0.moduleType == item.module && $0.available }?.menuBar.widgets.first { $0.type == item.widget }
            }
            let details = ListFormatter.localizedString(byJoining: widgets.map(widgetDescription))
            let button = NSButton(radioButtonWithTitle: localizedString(preset.name), target: self, action: #selector(self.toggle))
            button.tag = i
            button.font = .systemFont(ofSize: 13, weight: .medium)
            button.state = preset.name == "Default" ? .on : .off
            button.toolTip = details
            button.setAccessibilityHelp(details)
            self.radios.append(button)

            let bar = self.menuBarPreview(widgets)
            bar.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(self.boxClicked)))
            self.bars.append(bar)
            self.setSelected(bar, button.state == .on)
            options.addRow(with: [button, bar])
        }
        options.column(at: 0).xPlacement = .leading
        options.column(at: 1).xPlacement = .fill
        return options
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        for (button, bar) in zip(self.radios, self.bars) {
            self.setSelected(bar, button.state == .on)
        }
    }

    private func setSelected(_ bar: NSView, _ selected: Bool) {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let accent = NSColor.controlAccentColor
            bar.layer?.backgroundColor = (selected ? accent.withAlphaComponent(0.1) : NSColor.controlBackgroundColor).cgColor
            bar.layer?.borderWidth = selected ? 1.5 : 0
            bar.layer?.borderColor = accent.cgColor
        }
    }

    private func menuBarPreview(_ widgets: [SWidget]) -> NSView {
        let names = widgets.map { localizedString($0.module) }
        let summary = NSTextField(wrappingLabelWithString: names.isEmpty ? localizedString("Unavailable") : ListFormatter.localizedString(byJoining: names))
        summary.font = .systemFont(ofSize: 12)
        summary.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let bar = NSStackView(views: [summary, NSView()])
        bar.alignment = .centerY
        bar.spacing = Constants.Widget.spacing * 3
        bar.edgeInsets = NSEdgeInsets(top: 7, left: 14, bottom: 7, right: 14)
        bar.wantsLayer = true
        bar.layer?.cornerRadius = 10
        bar.layer?.cornerCurve = .continuous
        bar.heightAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
        for widget in widgets {
            bar.addArrangedSubview(widgetPreview(widget))
        }
        return bar
    }
    
    @objc private func toggle(_ sender: NSButton) {
        self.select(sender.tag)
    }
    
    @objc private func boxClicked(_ gesture: NSClickGestureRecognizer) {
        guard let bar = gesture.view, let index = self.bars.firstIndex(where: { $0 === bar }) else { return }
        self.radios[index].performClick(nil)
    }
    
    private func select(_ index: Int) {
        guard self.presets.indices.contains(index) else { return }
        
        self.radios.enumerated().forEach { $1.state = $0 == index ? .on : .off }
        self.bars.enumerated().forEach { self.setSelected($1, $0 == index) }
        
        var widgets: [ModuleType: widget_t] = [:]
        self.presets[index].items.forEach { widgets[$0.module] = $0.widget }
        
        for module in self.allModules {
            let name = module.stringValue
            if let widget = widgets[module] {
                Store.shared.set(key: "\(name)_state", value: true)
                Store.shared.set(key: "\(name)_widget", value: widget.rawValue)
            } else {
                Store.shared.set(key: "\(name)_state", value: false)
            }
        }
        
        let mounted = (NSApp.delegate as? AppDelegate)?.modulesMounted ?? false
        let names = self.allModules.map { $0.stringValue }
        
        modules.forEach { module in
            let name = module.config.name
            guard let index = names.firstIndex(of: name) else { return }
            let widget = widgets[self.allModules[index]]
            
            if !mounted {
                module.enabled = widget != nil && module.available
                return
            }
            
            if let widget = widget {
                module.menuBar.widgets.forEach { $0.toggle($0.type == widget) }
                NotificationCenter.default.post(name: .toggleModule, object: nil, userInfo: ["module": name, "state": true])
            } else {
                NotificationCenter.default.post(name: .toggleModule, object: nil, userInfo: ["module": name, "state": false])
            }
        }
    }
}

private class SetupView_startAtLogin: NSStackView {
    fileprivate let checkbox = NSButton(checkboxWithTitle: localizedString("Start the application automatically when starting your Mac"), target: nil, action: nil)
    private let preview = NSStackView()
    private let title = NSTextField(wrappingLabelWithString: "")
    private let message = NSTextField(wrappingLabelWithString: "")
    private let loginError = NSTextField(labelWithString: localizedString("Unavailable"))

    init() {
        super.init(frame: .zero)
        self.orientation = .vertical
        self.alignment = .centerX
        self.spacing = 24

        self.title.font = .systemFont(ofSize: 24, weight: .semibold)
        self.title.alignment = .center
        self.preview.alignment = .centerY
        self.preview.spacing = 22
        self.message.alignment = .center
        self.message.textColor = .secondaryLabelColor
        self.checkbox.target = self
        self.checkbox.action = #selector(self.toggle)
        self.checkbox.cell?.wraps = true
        self.loginError.isHidden = true
        self.loginError.textColor = .secondaryLabelColor

        self.addArrangedSubview(self.title)
        self.addArrangedSubview(self.preview)
        self.addArrangedSubview(self.message)
        self.addArrangedSubview(self.checkbox)
        self.addArrangedSubview(self.loginError)
        self.setCustomSpacing(6, after: self.checkbox)
        NSLayoutConstraint.activate([
            self.preview.widthAnchor.constraint(lessThanOrEqualTo: self.widthAnchor),
            self.message.widthAnchor.constraint(equalTo: self.widthAnchor, constant: -120),
            self.checkbox.widthAnchor.constraint(lessThanOrEqualTo: self.widthAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    fileprivate func refresh() {
        // Read the actual choices, including hardware availability, without applying a preset on navigation.
        self.preview.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let widgets = modules.filter { $0.available && $0.enabled }.flatMap { $0.menuBar.widgets.filter(\.isActive) }
        for widget in widgets {
            let label = NSTextField(labelWithString: localizedString(widget.module))
            label.font = .systemFont(ofSize: 12, weight: .medium)
            label.lineBreakMode = .byTruncatingTail
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let column = NSStackView(views: [widgetPreview(widget), label])
            column.orientation = .vertical
            column.alignment = .centerX
            column.spacing = 8
            self.preview.addArrangedSubview(column)
        }
        self.preview.isHidden = widgets.isEmpty
        self.title.stringValue = widgets.isEmpty ? localizedString("Finish setup") : localizedString("The configuration is completed")
        self.message.stringValue = widgets.isEmpty ? localizedString("No available widgets to configure") : localizedString("welcome_message")
        self.checkbox.state = LaunchAtLogin.isEnabled ? .on : .off
        self.loginError.isHidden = true
    }

    @objc private func toggle(_ sender: NSButton) {
        let requested = sender.state == .on
        LaunchAtLogin.isEnabled = requested
        let enabled = LaunchAtLogin.isEnabled
        sender.state = enabled ? .on : .off
        self.loginError.isHidden = enabled == requested
        if !Store.shared.exist(key: "runAtLoginInitialized") {
            Store.shared.set(key: "runAtLoginInitialized", value: true)
        }
    }
}

internal class SupportButtonView: NSButton {
    internal var callback: (() -> Void) = {}
    
    init(name: String, image: String, action: @escaping () -> Void) {
        self.callback = action
        
        super.init(frame: NSRect(x: 0, y: 0, width: 30, height: 30))
        
        self.title = name
        self.toolTip = name
        self.bezelStyle = .regularSquare
        self.translatesAutoresizingMaskIntoConstraints = false
        self.imageScaling = .scaleProportionallyDown
        self.image = image == "MacStats" ? NSApp.applicationIconImage : Bundle(for: type(of: self)).image(forResource: image)
        self.isBordered = false
        self.target = self
        self.focusRingType = .none
        self.action = #selector(self.click)
        self.wantsLayer = true
        self.alphaValue = 0.9
        
        self.addTrackingArea(NSTrackingArea(
            rect: NSRect(x: 0, y: 0, width: self.frame.width, height: self.frame.height),
            options: [NSTrackingArea.Options.activeAlways, NSTrackingArea.Options.mouseEnteredAndExited, NSTrackingArea.Options.activeInActiveApp],
            owner: self,
            userInfo: nil
        ))
        
        NSLayoutConstraint.activate([
            self.widthAnchor.constraint(equalToConstant: self.bounds.width),
            self.heightAnchor.constraint(equalToConstant: self.bounds.height)
        ])
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override func mouseEntered(with: NSEvent) {
        self.alphaValue = 1
        NSCursor.pointingHand.set()
    }
    
    public override func mouseExited(with: NSEvent) {
        self.alphaValue = 0.9
        NSCursor.arrow.set()
    }
    
    @objc private func click() {
        self.callback()
    }
}
