//
//  FloodZone.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/12/25.
//

import Foundation
import CoreLocation

// MARK: - Main FloodZone Model
struct FloodZone: Identifiable, Codable {
    let id: String  // Use String ID from API response
    let center: CLLocationCoordinate2D
    let radius: CLLocationDistance
    let severity: Int
    let title: String
    let description: String
    let timestamp: Date
    let expires: Date
    
    // Custom coding keys for API response
    enum CodingKeys: String, CodingKey {
        case id, center, radius, severity, title, description, timestamp, expires
    }
    
    // Manual decoding to handle CLLocationCoordinate2D
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        
        let centerContainer = try container.nestedContainer(keyedBy: CenterCodingKeys.self, forKey: .center)
        let latitude = try centerContainer.decode(Double.self, forKey: .latitude)
        let longitude = try centerContainer.decode(Double.self, forKey: .longitude)
        center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        
        radius = try container.decode(CLLocationDistance.self, forKey: .radius)
        severity = try container.decode(Int.self, forKey: .severity)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decode(String.self, forKey: .description)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
        expires = try container.decode(Date.self, forKey: .expires)
    }
    
    // Manual encoding to handle CLLocationCoordinate2D
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        
        var centerContainer = container.nestedContainer(keyedBy: CenterCodingKeys.self, forKey: .center)
        try centerContainer.encode(center.latitude, forKey: .latitude)
        try centerContainer.encode(center.longitude, forKey: .longitude)
        
        try container.encode(radius, forKey: .radius)
        try container.encode(severity, forKey: .severity)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(expires, forKey: .expires)
    }
    
    private enum CenterCodingKeys: String, CodingKey {
        case latitude
        case longitude
    }
    
    // Custom init for manual creation
    init(id: String = UUID().uuidString, center: CLLocationCoordinate2D, radius: CLLocationDistance, severity: Int, title: String, description: String, timestamp: Date = Date(), expires: Date) {
        self.id = id
        self.center = center
        self.radius = radius
        self.severity = severity
        self.title = title
        self.description = description
        self.timestamp = timestamp
        self.expires = expires
    }
}

// MARK: - CLLocationCoordinate2D Codable Extension
extension CLLocationCoordinate2D: Codable {
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let latitude = try container.decode(Double.self, forKey: .latitude)
        let longitude = try container.decode(Double.self, forKey: .longitude)
        self.init(latitude: latitude, longitude: longitude)
    }
    
    private enum CodingKeys: String, CodingKey {
        case latitude, longitude
    }
}

// MARK: - NOAA API Response Models
struct FloodAPIResponse: Codable {
    let type: String
    let features: [Feature]
}

struct Feature: Codable {
    let id: String
    let geometry: Geometry?
    let properties: Properties
}

struct Properties: Codable {
    let id: String
    let event: String
    let headline: String?
    let description: String?
    let severity: String?
    let sent: String?
    let effective: String?
    let expires: String?
    let areaDesc: String?
}

struct Geometry: Codable {
    let type: String
    let coordinates: [[[Double]]]?
    private enum CodingKeys: String, CodingKey { case type, coordinates }
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        if let polygon = try? container.decode([[[Double]]].self, forKey: .coordinates) { coordinates = polygon }
        else if let multiple = try? container.decode([[[[Double]]]].self, forKey: .coordinates) { coordinates = multiple.flatMap { $0 } }
        else { coordinates = nil }
    }
}
