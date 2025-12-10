//
//  GraphView.swift
//  lab6FallDetector
//
//  Created by Максим Пивоваров on 22.11.2025.
//

import SwiftUI

struct LineGraph: Shape {
    var dataPoints: [Double]
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard dataPoints.count > 1 else { return path }
        
        let range = (dataPoints.max() ?? 0) - (dataPoints.min() ?? 0)
        let stepX = rect.width / CGFloat(dataPoints.count - 1)
        let stepY = range == 0 ? 0 : rect.height / CGFloat(range)
        let minVal = dataPoints.min() ?? 0
        
        if dataPoints.count < 2 { return path }
        
        let startY = rect.height - CGFloat(dataPoints[0] - minVal) * stepY
        path.move(to: CGPoint(x: 0, y: startY))
        
        for index in 1..<dataPoints.count {
            let x = CGFloat(index) * stepX
            let y = rect.height - CGFloat(dataPoints[index] - minVal) * stepY
            path.addLine(to: CGPoint(x: x, y: y))
        }
        return path
    }
}

// Допоміжна функція для генерації кольору на основі ID пристрою
func colorForDevice(_ id: String) -> Color {
    let hash = id.hashValue
    let r = Double((hash >> 16) & 0xFF) / 255.0
    let g = Double((hash >> 8) & 0xFF) / 255.0
    let b = Double(hash & 0xFF) / 255.0
    return Color(red: abs(r), green: abs(g), blue: abs(b))
}
