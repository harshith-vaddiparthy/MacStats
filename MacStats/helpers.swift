//
//  helpers.swift
//  Stats
//
//  Created by Serhiy Mytrovtsiy on 13/07/2020.
//  Using Swift 5.0.
//  Running on macOS 10.15.
//
//  Copyright © 2020 Serhiy Mytrovtsiy. All rights reserved.
//

import Cocoa
import Kit

extension AppDelegate {
    internal func parseArguments() {
        let args = CommandLine.arguments
        if args.contains("--reset") {
            Store.shared.reset()
        }
        if let index = args.firstIndex(of: "--disable"), args.indices.contains(index + 1) {
            let names = Set(args[index + 1].lowercased().split(separator: ",").map(String.init))
            for module in modules where names.contains(module.config.name.lowercased()) {
                module.unmount()
            }
        }
    }
}

// MARK: - First launch

extension AppDelegate {
    internal func defaultValues() {
        if Store.shared.exist(key: "runAtLoginInitialized") {
            LaunchAtLogin.migrate()
        }
        self.updateDockIcon()
    }
    // Reopening the app before setup finishes should bring this same window forward.
    internal func setup(completion: @escaping () -> Void) {
        if Store.shared.exist(key: "setupProcess") || Store.shared.exist(key: "runAtLoginInitialized") {
            completion()
            return
        }
        let window = self.ensureSetupWindow()
        window.finishHandler = {
            Store.shared.set(key: "setupProcess", value: true)
            completion()
        }
        window.show()
    }
}

// MARK: - Menu bar

extension AppDelegate {
    @objc internal func listenForAppPause() {
        for module in modules {
            if self.pauseState && module.enabled {
                module.disable()
            } else if !self.pauseState && !module.enabled && Store.shared.bool(key: "\(module.config.name)_state", defaultValue: module.config.defaultState) {
                module.enable()
            }
        }
        self.icon()
    }
    // Keep a way back to Settings while all module widgets are paused.
    internal func icon() {
        if self.pauseState {
            guard self.menuBarItem == nil else { return }
            self.menuBarItem = NSStatusBar.system.statusItem(withLength: AppIcon.size.width)
            DispatchQueue.main.async {
                self.menuBarItem?.autosaveName = "MacStats"
            }
            self.menuBarItem?.button?.addSubview(AppIcon())
            self.menuBarItem?.button?.target = self
            self.menuBarItem?.button?.action = #selector(self.openSettings)
            self.menuBarItem?.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        } else if let item = self.menuBarItem {
            NSStatusBar.system.removeStatusItem(item)
            self.menuBarItem = nil
        }
    }
    @objc internal func openSettings() {
        NotificationCenter.default.post(name: .toggleSettings, object: nil, userInfo: ["module": "Dashboard"])
    }
}
