import SwiftUI

struct TouchCaptureView: View {
    @AppStorage("pcIP") private var pcIP = ""
    @AppStorage("tabletMode") private var tabletMode = false
    @AppStorage("areaSize") private var areaSize = 1.0   // 0.3 ... 1.0
    @AppStorage("areaX") private var areaX = 0.0         // -1 (left) ... 1 (right)
    @AppStorage("areaY") private var areaY = 0.0         // -1 (top) ... 1 (bottom)

    @State private var showSettings = false
    @State private var ipInput = ""
    private let pcPort: UInt16 = 5005

    @StateObject private var sender = UDPDeltaSender()

    // Largest area with the PC's aspect ratio that fits the iPad screen,
    // scaled by "Size" and shifted by the position sliders.
    // Returned as fractions (0-1) of the full view.
    private func areaNorm(for size: CGSize) -> CGRect {
        guard size.width > 0, size.height > 0, sender.pcAspect > 0 else {
            return CGRect(x: 0, y: 0, width: 1, height: 1)
        }
        var w = size.width
        var h = w / sender.pcAspect
        if h > size.height {
            h = size.height
            w = h * sender.pcAspect
        }
        w *= CGFloat(areaSize)
        h *= CGFloat(areaSize)
        let slackX = size.width - w
        let slackY = size.height - h
        let x = slackX / 2 + CGFloat(areaX) * slackX / 2
        let y = slackY / 2 + CGFloat(areaY) * slackY / 2
        return CGRect(x: x / size.width, y: y / size.height,
                      width: w / size.width, height: h / size.height)
    }

    var body: some View {
        GeometryReader { geo in
            let area = areaNorm(for: geo.size)

            ZStack {
                Color.black

                // Faint outline of the tablet area
                if tabletMode {
                    Rectangle()
                        .stroke(Color.gray.opacity(showSettings ? 0.8 : 0.3), lineWidth: 1)
                        .frame(width: area.width * geo.size.width,
                               height: area.height * geo.size.height)
                        .position(x: area.midX * geo.size.width,
                                  y: area.midY * geo.size.height)
                        .allowsHitTesting(false)
                }

                PencilCaptureRepresentable(
                    absoluteMode: tabletMode,
                    areaNorm: area,
                    onDelta: { dx, dy in sender.sendDelta(dx: dx, dy: dy) },
                    onAbsolute: { x, y in sender.sendAbsolute(x: x, y: y) }
                )

                // Status dot (top right)
                VStack {
                    HStack {
                        Spacer()
                        Circle()
                            .fill(sender.connected ? Color.green : Color.red)
                            .frame(width: 10, height: 10)
                            .padding(16)
                    }
                    Spacer()
                }
                .allowsHitTesting(false)

                // Settings button (top left, faint)
                VStack {
                    HStack {
                        Button {
                            ipInput = pcIP
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                .foregroundColor(Color.gray.opacity(0.4))
                                .padding(16)
                        }
                        Spacer()
                    }
                    Spacer()
                }

                if showSettings {
                    settingsPanel
                }
            }
        }
        .ignoresSafeArea()
        .statusBar(hidden: true)
        .onAppear {
            if pcIP.isEmpty {
                showSettings = true
            } else {
                sender.start(host: pcIP, port: pcPort)
            }
        }
    }

    private var settingsPanel: some View {
        VStack {
            Spacer()
            VStack(spacing: 14) {
                Text("Settings").foregroundColor(.white)

                TextField("PC IP, e.g. 192.168.1.23", text: $ipInput)
                    .keyboardType(.numbersAndPunctuation)
                    .textFieldStyle(.roundedBorder)

                Picker("Mode", selection: $tabletMode) {
                    Text("Trackpad").tag(false)
                    Text("Tablet").tag(true)
                }
                .pickerStyle(.segmented)

                if tabletMode {
                    sliderRow("Size", value: $areaSize, range: 0.3...1.0)
                    sliderRow("Left / Right", value: $areaX, range: -1...1)
                    sliderRow("Up / Down", value: $areaY, range: -1...1)
                }

                Button("Done") {
                    let newIP = ipInput.trimmingCharacters(in: .whitespaces)
                    if !newIP.isEmpty {
                        pcIP = newIP
                        sender.start(host: pcIP, port: pcPort)
                    }
                    showSettings = false
                }
                .foregroundColor(.white)
            }
            .padding(20)
            .frame(width: 400)
            .background(Color(white: 0.15))
            .cornerRadius(14)
            .environment(\.colorScheme, .dark)
            .padding(.bottom, 40)
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>,
                           range: ClosedRange<Double>) -> some View {
        HStack {
            Text(title)
                .foregroundColor(.white)
                .frame(width: 100, alignment: .leading)
            Slider(value: value, in: range)
        }
    }
}
