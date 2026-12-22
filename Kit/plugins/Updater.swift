//
//  Updater.swift
//  Kit
//
//  Created by Serhiy Mytrovtsiy on 14/04/2020.
//  Using Swift 5.0.
//  Running on macOS 10.15.
//
//  Copyright © 2020 Serhiy Mytrovtsiy. All rights reserved.
//

import Foundation

// Keep Kit's version comparison independent of delivery. MacStats opens release
// notes on request and never downloads or replaces another executable itself.
internal struct Version {
    let number: (major: Int, minor: Int, patch: Int)
    let beta: Int?

    init(_ value: String) {
        let parts = value.replacingOccurrences(of: "v", with: "").condenseWhitespace().components(separatedBy: "-")
        let numbers = parts[0].split(separator: ".").map { Int($0) ?? 0 }
        self.number = (
            numbers.first ?? 0,
            numbers.indices.contains(1) ? numbers[1] : 0,
            numbers.indices.contains(2) ? numbers[2] : 0
        )
        self.beta = parts.dropFirst().last.map { Int($0.replacingOccurrences(of: "beta", with: "")) ?? 0 }
    }
}
