import SwiftUI

// Keep preview entry points separate from scene construction and live services.
#Preview("Flood neighborhood") { ARFloodVisualizerView() }
#Preview("Vehicle flood study") { CarEvacuationSimulationView() }
#Preview("Deep water") { Flood3DVisualizationView(floodHeight: 6) }
