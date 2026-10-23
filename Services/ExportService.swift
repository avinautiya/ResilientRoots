import Foundation
import UIKit
import PDFKit

class ExportService {
    static let shared = ExportService()
    
    private init() {}
    
    func exportRecoveryBundle(estimate: DamageEstimate, gptSummary: String) -> Data? {
        let pdfMetaData = [
            kCGPDFContextCreator: "ResilientRoots",
            kCGPDFContextAuthor: "Financial Assistance System",
            kCGPDFContextTitle: "Flood Recovery Bundle"
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4 size
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { context in
            context.beginPage()
            
            let titleAttributes = [
                NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 24),
                NSAttributedString.Key.foregroundColor: UIColor.black
            ]
            
            let subtitleAttributes = [
                NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16),
                NSAttributedString.Key.foregroundColor: UIColor.darkGray
            ]
            
            let bodyAttributes = [
                NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12),
                NSAttributedString.Key.foregroundColor: UIColor.black
            ]
            
            var yPosition: CGFloat = 50
            
            // Title
            "Flood Recovery Bundle".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: titleAttributes)
            yPosition += 40
            
            // Property Information
            "Property Information".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: subtitleAttributes)
            yPosition += 25
            
            "Property Type: \(estimate.propertyType.rawValue)".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: bodyAttributes)
            yPosition += 20
            
            "Flood Severity: \(estimate.severity.rawValue)".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: bodyAttributes)
            yPosition += 20
            
            "Location: \(estimate.zip)".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: bodyAttributes)
            yPosition += 30
            
            // Cost Estimate
            "Cost Estimate".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: subtitleAttributes)
            yPosition += 25
            
            "Total Estimated Cost: $\(Int(estimate.totalRange[0])) - $\(Int(estimate.totalRange[1]))".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: bodyAttributes)
            yPosition += 30
            
            // Category Breakdown
            "Category Breakdown:".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: subtitleAttributes)
            yPosition += 25
            
            for (category, costs) in estimate.categories.sorted(by: { $0.key < $1.key }) {
                "\(category.capitalized): $\(Int(costs[0])) - $\(Int(costs[1]))".draw(at: CGPoint(x: 70, y: yPosition), withAttributes: bodyAttributes)
                yPosition += 15
            }
            
            yPosition += 20
            
            // GPT Summary
            if !gptSummary.isEmpty {
                "Recovery Summary:".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: subtitleAttributes)
                yPosition += 25
                
                let summaryRect = CGRect(x: 50, y: yPosition, width: 495, height: 200)
                gptSummary.draw(in: summaryRect, withAttributes: bodyAttributes)
                yPosition += 220
            }
            
            // Photo Tags
            if !estimate.photoTags.isEmpty {
                "Damage Photos:".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: subtitleAttributes)
                yPosition += 25
                
                "Detected: \(estimate.photoTags.joined(separator: ", "))".draw(at: CGPoint(x: 50, y: yPosition), withAttributes: bodyAttributes)
                yPosition += 30
            }
            
            // Footer
            "Generated on: \(estimate.createdAt.formatted(date: .abbreviated, time: .omitted))".draw(at: CGPoint(x: 50, y: 800), withAttributes: bodyAttributes)
        }
        
        return data
    }
    
    func savePDFToDocuments(data: Data, filename: String) -> URL? {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        
        let fileURL = documentsPath.appendingPathComponent(filename)
        
        do {
            try data.write(to: fileURL)
            return fileURL
        } catch {
            print("Error saving PDF: \(error)")
            return nil
        }
    }
} 