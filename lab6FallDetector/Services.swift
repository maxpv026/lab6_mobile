//
//  Services.swift
//  lab6FallDetector
//
//  Created by Максим Пивоваров on 22.11.2025.
//

import Foundation
import CoreMotion
import Firebase
import FirebaseFirestore
import FirebaseAuth
import Combine

class AppManager: ObservableObject {
    // MARK: - Auth Properties
    @Published var isAuthenticated = false
    @Published var userEmail = ""
    @Published var authError = ""
    
    // MARK: - Sensor Properties
    private let motionManager = CMMotionManager()
    @Published var currentReading: MagneticReading?
    @Published var isRecording = false
    private var timer: Timer?
    
    // MARK: - Data Properties
    private var db = Firestore.firestore()
    @Published var historicalData: [MagneticReading] = []
    
    // Для фільтрації графіку (Lab 6)
    @Published var availableDevices: Set<String> = []
    @Published var selectedDeviceFilter: String? = nil // nil = показувати всі
    
    init() {
        // Перевірка авторизації при запуску
        if Auth.auth().currentUser != nil {
            self.isAuthenticated = true
            self.userEmail = Auth.auth().currentUser?.email ?? ""
            self.fetchData()
        }
    }
    
    // MARK: - Lab 6: Authentication
    func signIn(email: String, pass: String) {
        Auth.auth().signIn(withEmail: email, password: pass) { [weak self] result, error in
            if let err = error {
                self?.authError = err.localizedDescription
            } else {
                self?.isAuthenticated = true
                self?.userEmail = email
                self?.fetchData()
            }
        }
    }
    
    func signUp(email: String, pass: String) {
        Auth.auth().createUser(withEmail: email, password: pass) { [weak self] result, error in
            if let err = error {
                self?.authError = err.localizedDescription
            } else {
                self?.signIn(email: email, pass: pass)
            }
        }
    }
    
    func signOut() {
        try? Auth.auth().signOut()
        self.isAuthenticated = false
        self.historicalData.removeAll()
    }
    
    // MARK: - Lab 4: Sensor Logic (Magnetometer) [cite: 43, 65]
    func startRecording(interval: TimeInterval = 1.0) {
        guard motionManager.isMagnetometerAvailable else { return }
        
        motionManager.magnetometerUpdateInterval = 0.1
        motionManager.startMagnetometerUpdates()
        
        isRecording = true
        
        // Періодичний запис у БД (кожні N секунд) [cite: 20]
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self, let data = self.motionManager.magnetometerData else { return }
            
            let x = data.magneticField.x
            let y = data.magneticField.y
            let z = data.magneticField.z
            // Розрахунок magnitude: sqrt(x^2 + y^2 + z^2)
            let magnitude = sqrt(pow(x, 2) + pow(y, 2) + pow(z, 2))
            
            let reading = MagneticReading(x: x, y: y, z: z, magnitude: magnitude)
            self.currentReading = reading
            self.saveToCloud(reading)
        }
    }
    
    func stopRecording() {
        motionManager.stopMagnetometerUpdates()
        timer?.invalidate()
        timer = nil
        isRecording = false
    }
    
    // MARK: - Lab 6: Cloud Sync & Conflict Handling [cite: 111, 114]
    private func saveToCloud(_ reading: MagneticReading) {
        do {
            // Firestore автоматично генерує ID та обробляє офлайн режим
            // Це виконує вимогу "збереження всіх записів" для уникнення конфліктів
            try db.collection("magnetometer_readings").addDocument(from: reading)
        } catch {
            print("Error saving: \(error)")
        }
    }
    
    private func fetchData() {
        // Слухач змін у реальному часі (Real-time Sync)
        db.collection("magnetometer_readings")
            .order(by: "timestamp", descending: true)
            .limit(to: 500) // Обмеження для продуктивності
            .addSnapshotListener { [weak self] snapshot, error in
                guard let documents = snapshot?.documents else { return }
                
                let readings = documents.compactMap { try? $0.data(as: MagneticReading.self) }
                
                DispatchQueue.main.async {
                    self?.historicalData = readings
                    // Збираємо унікальні ID пристроїв для фільтру
                    self?.availableDevices = Set(readings.map { $0.deviceId })
                }
            }
    }
    
    func clearHistory() {
        // Очищення тільки локального відображення або видалення з БД (Lab 4 вимога [cite: 33])
        // Для спрощення видаляємо локально, але в Lab 6 часто заборонено видаляти чужі дані
        historicalData.removeAll()
    }
    func generateCSVFile() -> URL? {
        let fileName = "Magnetometer_Data.csv"
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        // Заголовки стовпців
        var csvText = "Timestamp,Magnitude,X,Y,Z,DeviceModel,DeviceID\n"
        
        // Форматування дати
        let dateFormatter = ISO8601DateFormatter()
        
        // Проходимо по всіх збережених даних
        for reading in historicalData {
            let date = dateFormatter.string(from: reading.timestamp)
            let line = "\(date),\(reading.magnitude),\(reading.x),\(reading.y),\(reading.z),\(reading.deviceModel),\(reading.deviceId)\n"
            csvText.append(line)
        }
        
        // Запис у файл
        do {
            try csvText.write(to: path, atomically: true, encoding: .utf8)
            return path
        } catch {
            print("Помилка створення CSV: \(error)")
            return nil
        }
    }
}
