//
//  PlatformTypes.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/13/25.
//
#if canImport(AppKit)
import AppKit
typealias PlatformImage = NSImage
#elseif canImport(UIKit)
import UIKit
typealias PlatformImage = UIImage
#endif
