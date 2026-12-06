import SwiftUI

struct TouchCaptureView: View {
    @AppStorage("pcIP") private var pcIP = ""   // remembered between launches
    @State private var showSettings = false
    @State private var ipInput = ""
    private let pcPort: UInt16 = 5005

    @StateObject private var sender = UDPDeltaSender()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Status dot (top right)
            VStack {
                HStack {
                    Spacer()
                    Circle()
                        .fill(sender.connected ? Color.green : Color.red)
                        .frame(width: 10, height: 10)
                        .padding()
                }
                Spacer()
            }
            .allowsHitTesting(false)

            PencilCaptureRepresentable(
                onDelta: { dx, dy in
                    sender.sendDelta(dx: dx, dy: dy)
                }
            )

            // Settings button (top left, faint so it stays out of the way)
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
                VStack(spacing: 14) {
                    Text("PC IP address")
                        .foregroundColor(.white)
                    TextField("192.168.1.23", text: $ipInput)
                        .keyboardType(.numbersAndPunctuation)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 220)
                    HStack(spacing: 30) {
                        Button("Cancel") { showSettings = false }
                        Button("Save") {
                            pcIP = ipInput.trimmingCharacters(in: .whitespaces)
                            showSettings = false
                            if !pcIP.isEmpty {
                                sender.start(host: pcIP, port: pcPort)
                            }
                        }
                    }
                }
                .padding(24)
                .background(Color(white: 0.15))
                .cornerRadius(14)
            }
        }
        .onAppear {
            if pcIP.isEmpty {
                showSettings = true          // first launch: ask for the IP
            } else {
                sender.start(host: pcIP, port: pcPort)
            }
        }
    }
}
