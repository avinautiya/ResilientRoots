//
//  ImagePickerView.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/13/25.
//
import SwiftUI
import PhotosUI

struct ImagePickerView: View {
    #if os(iOS)
    @State private var selectedImage: UIImage?
    #elseif os(macOS)
    @State private var selectedImage: NSImage?
    #endif
    
    @State private var selectedItem: PhotosPickerItem?
    @State private var isPickerPresented = false
    
    var body: some View {
        VStack(spacing: 20) {
            if let image = selectedImage {
                #if os(iOS)
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 300)
                #elseif os(macOS)
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 300)
                #endif
            } else {
                Rectangle()
                    .fill(AppPalette.paper)
                    .frame(height: 300)
                    .overlay(Text("No Image Selected").foregroundColor(AppPalette.ink))
            }
            
            Button("Select Image") {
                isPickerPresented = true
            }
            .padding()
            .background(AppPalette.ink)
            .foregroundColor(AppPalette.paper)
            .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
        }
        .padding()
        .photosPicker(
            isPresented: $isPickerPresented,
            selection: $selectedItem,
            matching: .images
        )
        .onChange(of: selectedItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self) {
                    #if os(iOS)
                    selectedImage = UIImage(data: data)
                    #elseif os(macOS)
                    selectedImage = NSImage(data: data)
                    #endif
                }
            }
        }
    }
}
