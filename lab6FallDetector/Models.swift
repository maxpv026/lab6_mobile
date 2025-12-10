//
//  Models.swift
//  lab6FallDetector
//
//  Created by Максим Пивоваров on 22.11.2025.
//
import Foundation
import FirebaseFirestore

// Модель запису магнітометра
struct MagneticReading: Identifiable, Codable, Hashable {
    @DocumentID var id: String? // ID для Firestore
    let timestamp: Date
    let x: Double
    let y: Double
    let z: Double
    let magnitude: Double // Сила магнітного поля (Тл) [cite: 66]
    
    // Метадані (Lab 6 вимога)
    let deviceId: String
    let deviceModel: String
    let deviceOS: String
    
    // Ініціалізатор для створення запису
    init(x: Double, y: Double, z: Double, magnitude: Double) {
        self.timestamp = Date()
        self.x = x
        self.y = y
        self.z = z
        self.magnitude = magnitude
        
        // Автоматичне заповнення метаданих
        let device = UIDevice.current
        self.deviceId = UIDevice.current.identifierForVendor?.uuidString ?? "unknown_id"
        self.deviceModel = device.model
        self.deviceOS = "iOS \(device.systemVersion)"
    }
}

