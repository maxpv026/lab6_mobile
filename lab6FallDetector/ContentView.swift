//
//  ContentView.swift
//  lab6FallDetector
//
//  Created by Максим Пивоваров on 22.11.2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject var appManager = AppManager()
    
    var body: some View {
        Group {
            if appManager.isAuthenticated {
                MainTabView(manager: appManager)
            } else {
                LoginView(manager: appManager)
            }
        }
    }
}

// MARK: - Login Screen [cite: 109, 110]
struct LoginView: View {
    @ObservedObject var manager: AppManager
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Magneto Lab 6").font(.largeTitle).bold()
            
            TextField("Email", text: $email)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .autocapitalization(.none)
            
            SecureField("Password", text: $password)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            if !manager.authError.isEmpty {
                Text(manager.authError).foregroundColor(.red).font(.caption)
            }
            
            Button(action: {
                if isSignUp {
                    manager.signUp(email: email, pass: password)
                } else {
                    manager.signIn(email: email, pass: password)
                }
            }) {
                Text(isSignUp ? "Зареєструватись" : "Увійти")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            
            Button("Переключити на \(isSignUp ? "Вхід" : "Реєстрацію")") {
                isSignUp.toggle()
            }
        }
        .padding()
    }
}

// MARK: - Main Tab View
struct MainTabView: View {
    @ObservedObject var manager: AppManager
    
    var body: some View {
        TabView {
            SensorView(manager: manager)
                .tabItem { Label("Сенсор", systemImage: "wave.3.left") }
            
            HistoryView(manager: manager)
                .tabItem { Label("Графік", systemImage: "chart.xyaxis.line") }
                
            SettingsView(manager: manager)
                .tabItem { Label("Налаштування", systemImage: "gear") }
        }
    }
}

// MARK: - Screen 1: Sensor Control [cite: 30]
struct SensorView: View {
    @ObservedObject var manager: AppManager
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Поточні покази магнітометра")
                .font(.headline)
            
            if let data = manager.currentReading {
                VStack {
                    Text(String(format: "Magnitude: %.2f µT", data.magnitude))
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(data.magnitude > 100 ? .red : .green) // Аномалія [cite: 66]
                    
                    HStack {
                        Text("X: \(Int(data.x))")
                        Text("Y: \(Int(data.y))")
                        Text("Z: \(Int(data.z))")
                    }.font(.caption)
                }
            } else {
                Text("Немає даних").foregroundColor(.gray)
            }
            
            Button(action: {
                manager.isRecording ? manager.stopRecording() : manager.startRecording()
            }) {
                Image(systemName: manager.isRecording ? "stop.circle.fill" : "play.circle.fill")
                    .resizable()
                    .frame(width: 80, height: 80)
                    .foregroundColor(manager.isRecording ? .red : .green)
            }
            Text(manager.isRecording ? "Запис даних..." : "Очікування")
        }
    }
}

// MARK: - Screen 2: History & Graph [cite: 31, 128]
struct HistoryView: View {
    @ObservedObject var manager: AppManager
    
    // 1. Додаємо змінні стану для меню "Поділитися"
    @State private var showShareSheet = false
    @State private var csvURL: URL?
    
    var filteredData: [MagneticReading] {
        if let filterId = manager.selectedDeviceFilter {
            return manager.historicalData.filter { $0.deviceId == filterId }
        }
        return manager.historicalData
    }
    
    var body: some View {
        NavigationView { // Обгортаємо у NavigationView, якщо його ще немає
            VStack {
                // Фільтр пристроїв (Ваш існуючий код)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        Button("Всі") { manager.selectedDeviceFilter = nil }
                            .padding(8)
                            .background(manager.selectedDeviceFilter == nil ? Color.blue : Color.gray.opacity(0.3))
                            .cornerRadius(8)
                            .foregroundColor(.white)
                        
                        ForEach(Array(manager.availableDevices), id: \.self) { deviceId in
                            Button(action: { manager.selectedDeviceFilter = deviceId }) {
                                Text(String(deviceId.prefix(6)))
                                    .padding(8)
                                    .background(manager.selectedDeviceFilter == deviceId ? colorForDevice(deviceId) : Color.gray.opacity(0.3))
                                    .cornerRadius(8)
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .padding()
                }
                
                // Графік (Ваш існуючий код)
                ZStack {
                    Color.black.opacity(0.05).cornerRadius(12)
                    if manager.selectedDeviceFilter != nil {
                        LineGraph(dataPoints: filteredData.map { $0.magnitude }.reversed())
                            .stroke(colorForDevice(manager.selectedDeviceFilter!), lineWidth: 2)
                            .padding()
                    } else {
                        ForEach(Array(manager.availableDevices), id: \.self) { devId in
                            let devData = manager.historicalData.filter({ $0.deviceId == devId }).map({ $0.magnitude }).reversed()
                            LineGraph(dataPoints: Array(devData))
                                .stroke(colorForDevice(devId), lineWidth: 2)
                        }
                        .padding()
                    }
                }
                .frame(height: 200)
                .padding(.horizontal)
                
                // Список (Ваш існуючий код)
                List(filteredData) { reading in
                    VStack(alignment: .leading) {
                        HStack {
                            Text("\(reading.magnitude, specifier: "%.2f") µT").bold()
                            Spacer()
                            Text(reading.timestamp, style: .time)
                        }
                        Text("Device: \(reading.deviceModel)").font(.caption).foregroundColor(.gray)
                    }
                }
            }
            .navigationBarTitle("Історія", displayMode: .inline)
            // 2. Додаємо кнопку в Toolbar
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        // Генеруємо файл і показуємо меню
                        if let url = manager.generateCSVFile() {
                            self.csvURL = url
                            self.showShareSheet = true
                        }
                    }) {
                        Image(systemName: "square.and.arrow.up") // Іконка "Share"
                    }
                }
            }
            // 3. Виклик ShareSheet
            .sheet(isPresented: $showShareSheet) {
                if let url = csvURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }
}
struct StatView: View {
    let title: String
    let value: Double
    var body: some View {
        VStack {
            Text(title).font(.caption).foregroundColor(.gray)
            Text(String(format: "%.1f", value)).bold()
        }.frame(maxWidth: .infinity)
    }
}

// MARK: - Screen 3: Settings
struct SettingsView: View {
    @ObservedObject var manager: AppManager
    
    var body: some View {
        Form {
            Section(header: Text("Користувач")) {
                Text(manager.userEmail)
                Button("Вийти") {
                    manager.signOut()
                }.foregroundColor(.red)
            }
            
            Section(header: Text("Дані")) {
                Button("Очистити локальну історію") {
                    manager.clearHistory()
                }
            }
        }
    }
}
struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
