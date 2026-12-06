import SwiftUI

struct TouchCaptureView: View {
    // Put your PC's IP here (the PC app shows it in its window)
    private let pcIP = "192.168.1.100"
    private let pcPort: UInt16 = 5005

    @StateObject private var sender = UDPDeltaSender()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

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

            PencilCaptureRepresentable(
                onDelta: { dx, dy in
                    sender.sendDelta(dx: dx, dy: dy)
                }
            )
        }
        .onAppear {
            sender.start(host: pcIP, port: pcPort)
        }
    }
}
