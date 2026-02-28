import SwiftUI
import Foundation

struct ContentView: View {
    @State private var isEnabled: Bool = false
    @State private var shutdownHour: Int = 2
    @State private var shutdownMinute: Int = 30

    // Evita que el Toggle dispare acciones cuando cambiamos estado de forma programática
    @State private var suppressToggleAction = false

    var body: some View {
        ZStack {
            backgroundLayer

            VStack(spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "power.circle.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white.opacity(0.95))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto Shutdown")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Programa un apagado diario")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.78))
                    }

                    Spacer()

                    statusBadge
                }

                VStack(spacing: 10) {
                    Toggle("Activar apagado automático", isOn: $isEnabled)
                        .toggleStyle(.switch)
                        .tint(.mint)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .onChange(of: isEnabled) { _, newValue in
                            guard !suppressToggleAction else { return }
                            if newValue {
                                scheduleShutdown()
                            } else {
                                cancelShutdown()
                            }
                        }

                    HStack(spacing: 8) {
                        Label("Hora", systemImage: "clock.badge.checkmark")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                        Spacer()
                        DatePicker(
                            "",
                            selection: selectedTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .controlSize(.small)
                        .font(.system(.body, design: .rounded).monospacedDigit())
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(.white.opacity(0.14))
                    )
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(.white.opacity(0.20), lineWidth: 1)
                )
            }
            .padding(12)
        }
        .frame(width: 320, height: 190)
        .onAppear {
            // Evita que el Toggle ejecute nada mientras sincronizamos estado inicial
            suppressToggleAction = true
            loadCurrentShutdown()
            // Rehabilitar acciones del toggle tras cargar estado
            DispatchQueue.main.async { suppressToggleAction = false }
        }
    }

    private var selectedTimeBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = shutdownHour
                comps.minute = shutdownMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                shutdownHour = comps.hour ?? 2
                shutdownMinute = comps.minute ?? 30

                // Desactivar visualmente sin ejecutar cancelShutdown()
                if isEnabled {
                    suppressToggleAction = true
                    isEnabled = false
                    // Rehabilitar el onChange en el siguiente ciclo del runloop
                    DispatchQueue.main.async { suppressToggleAction = false }
                }
            }
        )
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isEnabled ? .green : .red)
                .frame(width: 7, height: 7)
            Text(isEnabled ? "ON \(formattedTime())" : "OFF")
                .font(.system(size: 11, weight: .bold, design: .rounded))
        }
        .foregroundStyle(.white.opacity(0.95))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.thinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(.white.opacity(0.25), lineWidth: 1)
        )
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.30, green: 0.05, blue: 0.08),
                    Color(red: 0.55, green: 0.09, blue: 0.12),
                    Color(red: 0.80, green: 0.22, blue: 0.18)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color(red: 1.0, green: 0.45, blue: 0.35).opacity(0.36))
                .frame(width: 160, height: 160)
                .blur(radius: 40)
                .offset(x: 95, y: -85)

            Circle()
                .fill(Color(red: 1.0, green: 0.20, blue: 0.24).opacity(0.34))
                .frame(width: 180, height: 180)
                .blur(radius: 46)
                .offset(x: -110, y: 78)

            Image(systemName: "moon.stars.fill")
                .font(.system(size: 86, weight: .regular))
                .foregroundStyle(.white.opacity(0.13))
                .offset(x: 98, y: 54)
        }
        .ignoresSafeArea()
    }

    // MARK: - UI
    func statusText() -> String {
        if isEnabled {
            return String(format: "✅ Apagado diario programado a %02d:%02d", shutdownHour, shutdownMinute)
        } else {
            return "❌ Apagado automático desactivado"
        }
    }

    private func formattedTime() -> String {
        String(format: "%02d:%02d", shutdownHour, shutdownMinute)
    }

    // MARK: - pmset acciones
    func scheduleShutdown() {
        let timeArg = String(format: "%02d:%02d", shutdownHour, shutdownMinute)
        let command = "pmset repeat shutdown MTWRFSU \(timeArg):00"
        _ = runShellWithSudo(command)
    }

    func cancelShutdown() {
        // Cancelar solo el tipo "shutdown" de los eventos repetitivos
        let command = "pmset repeat cancel shutdown"
        _ = runShellWithSudo(command)
    }

    // MARK: - Cargar estado inicial desde pmset
    func loadCurrentShutdown() {
        // 1) Intenta con `pmset -g sched` (muestra “Repeating power events:  shutdown at 2:30AM every day”)
        var output = runShell("pmset -g sched")

        if !extractShutdown(from: output) {
            // 2) Fallback: algunos sistemas muestran info útil en `pmset -g repeat`
            output = runShell("pmset -g repeat")
            _ = extractShutdown(from: output)
        }
    }

    /// Extrae hora/minuto de una línea tipo: "shutdown at 2:30AM every day"
    /// y ajusta `isEnabled`, `shutdownHour`, `shutdownMinute`. Devuelve true si encontró algo.
    @discardableResult
    func extractShutdown(from text: String) -> Bool {
        // Busca "shutdown at HH:MM(AM|PM)?"
        let pattern = #"shutdown\s+at\s+(\d{1,2}):(\d{2})(AM|PM)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return false
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else {
            // No hay evento de "shutdown" repetitivo
            isEnabled = false
            return false
        }

        // Capturas: 1=hora, 2=minuto, 3=AM/PM?
        func group(_ i: Int) -> String? {
            guard let r = Range(match.range(at: i), in: text) else { return nil }
            return String(text[r])
        }
        guard
            let hStr = group(1), let mStr = group(2),
            var h = Int(hStr), let m = Int(mStr)
        else {
            isEnabled = false
            return false
        }

        if let ampm = group(3)?.uppercased() {
            if ampm == "PM", h < 12 { h += 12 }
            if ampm == "AM", h == 12 { h = 0 }
        }

        // Actualiza estado UI (sin disparar acciones gracias al flag externo)
        shutdownHour = max(0, min(23, h))
        shutdownMinute = max(0, min(59, m))
        isEnabled = true
        return true
    }

    // MARK: - Shell helpers
    @discardableResult
    func runShellWithSudo(_ command: String) -> String {
        // Escapa comillas para AppleScript
        let escaped = command.replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escaped)\" with administrator privileges"

        let task = Process()
        task.launchPath = "/usr/bin/osascript"
        task.arguments = ["-e", script]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe
        task.launch()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }

    @discardableResult
    func runShell(_ command: String) -> String {
        let task = Process()
        task.launchPath = "/bin/zsh"
        task.arguments = ["-c", command]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe
        task.launch()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }
}
