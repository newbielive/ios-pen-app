import Foundation
import Network

class UDPDeltaSender: ObservableObject {
    @Published var connected = false
    private var connection: NWConnection?
    private var lastAck = Date.distantPast
    private var timer: Timer?
    private var host = ""
    private var port: UInt16 = 5005

    func start(host: String, port: UInt16) {
        self.host = host
        self.port = port
        openConnection()

        // Ping once a second; the PC answers "ACK". Green dot = recent ACK.
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.connection?.send(content: "HELLO".data(using: .utf8),
                                  completion: .contentProcessed { _ in })
            self.connected = Date().timeIntervalSince(self.lastAck) < 3.0
        }
    }

    private func openConnection() {
        connection?.cancel()
        let conn = NWConnection(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(rawValue: port)!,
            using: .udp
        )
        conn.stateUpdateHandler = { [weak self] state in
            if case .failed = state {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self?.openConnection()
                }
            }
        }
        conn.start(queue: .main)
        connection = conn
        receiveLoop(conn)
    }

    private func receiveLoop(_ conn: NWConnection) {
        conn.receiveMessage { [weak self] data, _, _, error in
            if let data = data, String(data: data, encoding: .utf8) == "ACK" {
                self?.lastAck = Date()
                self?.connected = true
            }
            if error == nil {
                self?.receiveLoop(conn)
            }
        }
    }

    func sendDelta(dx: CGFloat, dy: CGFloat) {
        let message = "\(dx),\(dy)"
        guard let data = message.data(using: .utf8) else { return }
        connection?.send(content: data, completion: .contentProcessed { _ in })
    }
}
