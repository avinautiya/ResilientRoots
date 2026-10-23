//
//  AidResourcesView.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/12/25.
//

import SwiftUI

struct AidResource: Identifiable {
    let id = UUID()
    let name: String
    let phone: String
    let website: String
    let description: String?
}

enum EmergencyCategory: String, CaseIterable, Identifiable {
    case floodRelief = "Flood Relief"
    case medical = "Medical Assistance"
    case mentalHealth = "Mental Health"
    case utilities = "Utility & Housing Support"
    case government = "Government Assistance"

    var id: String { rawValue }
}

let categorizedAidResources: [EmergencyCategory: [AidResource]] = [
    .floodRelief: [
        AidResource(name: "Texas Flood Relief Fund",
                    phone: "123-456-7890",
                    website: "https://texasfloodrelief.org",
                    description: "Financial aid and supplies for flood victims."),
        AidResource(name: "American Red Cross Texas",
                    phone: "1-800-733-2767",
                    website: "https://www.redcross.org/local/texas.html",
                    description: "Disaster relief and emergency services."),
        AidResource(name: "Salvation Army Disaster Services",
                    phone: "1-800-725-2769",
                    website: "https://salvationarmyusa.org",
                    description: "Shelter, food, and recovery assistance.")
    ],
    .medical: [
        AidResource(name: "Local Emergency Services",
                    phone: "911",
                    website: "",
                    description: "Call for medical or rescue emergencies."),
        AidResource(name: "FEMA Medical Assistance Helpline",
                    phone: "1-800-621-3362",
                    website: "https://www.fema.gov",
                    description: "Medical help during disasters.")
    ],
    .mentalHealth: [
        AidResource(name: "Disaster Distress Helpline",
                    phone: "1-800-985-5990",
                    website: "https://www.samhsa.gov/find-help/disaster-distress-helpline",
                    description: "24/7 crisis counseling for disaster survivors."),
        AidResource(name: "NAMI HelpLine",
                    phone: "1-800-950-6264",
                    website: "https://www.nami.org/help",
                    description: "Support for mental health concerns.")
    ],
    .utilities: [
        AidResource(name: "Texas 211 (Essential Services)",
                    phone: "211",
                    website: "https://www.211texas.org",
                    description: "Find local food, shelter, housing, and utilities."),
        AidResource(name: "Texas Housing & Emergency Shelter",
                    phone: "1-877-541-7905",
                    website: "https://www.yourtexasbenefits.com",
                    description: "Assistance with rent, shelters, and housing.")
    ],
    .government: [
        AidResource(name: "FEMA Disaster Assistance",
                    phone: "1-800-621-3362",
                    website: "https://www.disasterassistance.gov",
                    description: "Federal aid and recovery resources."),
        AidResource(name: "Texas Division of Emergency Management",
                    phone: "512-424-2208",
                    website: "https://tdem.texas.gov",
                    description: "State-wide emergency response coordination.")
    ]
]

struct AidResourcesView: View {
    @Environment(\.openURL) var openURL

    var body: some View {
        NavigationView {
            List {
                ForEach(EmergencyCategory.allCases) { category in
                    if let resources = categorizedAidResources[category] {
                        Section(header: Text(category.rawValue)) {
                            ForEach(resources) { resource in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(resource.name)
                                        .font(.headline)
                                    if let desc = resource.description {
                                        Text(desc)
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }
                                    HStack(spacing: 20) {
                                        if !resource.phone.isEmpty {
                                            Button {
                                                if let url = URL(string: "tel://\(resource.phone.filter { $0.isNumber })") {
                                                    openURL(url)
                                                }
                                            } label: {
                                                Label(resource.phone, systemImage: "phone.fill")
                                                    .foregroundColor(.blue)
                                            }
                                        }
                                        if !resource.website.isEmpty {
                                            Button {
                                                if let url = URL(string: resource.website) {
                                                    openURL(url)
                                                }
                                            } label: {
                                                Label("Website", systemImage: "globe")
                                                    .foregroundColor(.blue)
                                            }
                                        }
                                    }
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Aid Resources")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
