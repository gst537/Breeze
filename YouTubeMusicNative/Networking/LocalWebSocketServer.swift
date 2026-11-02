import Foundation
import Network

public protocol LocalWebSocketServerDelegate: AnyObject {
    func server(_ server: LocalWebSocketServer, didReceiveTrackState state: TrackState)
    func server(_ server: LocalWebSocketServer, didChangeConnectionCount count: Int)
}

public final class LocalWebSocketServer {
    public weak var delegate: LocalWebSocketServerDelegate?

    private var listener: NWListener?
    private let port: NWEndpoint.Port = 49152
    private let queue = DispatchQueue(label: "com.tarungs.ytmusic.websocket", qos: .userInitiated)

    private var connections: [NWConnection] = []
    private let lock = NSLock()

    public init() {}

    public func start() {
        queue.async { [weak self] in
            self?.setupListener()
        }
    }

    public func stop() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.lock.lock()
            for connection in self.connections {
                connection.cancel()
            }
            self.connections.removeAll()
            self.lock.unlock()

            self.listener?.cancel()
            self.listener = nil

            DispatchQueue.main.async {
                self.delegate?.server(self, didChangeConnectionCount: 0)
            }
        }
    }

    private func setupListener() {
        do {
            let parameters = NWParameters.tcp
            let wsOptions = NWProtocolWebSocket.Options()
            wsOptions.autoReplyPing = true
            parameters.defaultProtocolStack.applicationProtocols.insert(wsOptions, at: 0)
            parameters.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: port)

            listener = try NWListener(using: parameters, on: port)
            listener?.stateUpdateHandler = { [weak self] state in
                guard let self = self else { return }
                switch state {
                case .ready:
                    print("[WebSocket Server] Listening on 127.0.0.1:\(self.port)")
                case .failed(let error):
                    print("[WebSocket Server] Failed with error: \(error)")
                case .cancelled:
                    print("[WebSocket Server] Cancelled")
                default:
                    break
                }
            }

            listener?.newConnectionHandler = { [weak self] connection in
                self?.handleNewConnection(connection)
            }

            listener?.start(queue: queue)
        } catch {
            print("[WebSocket Server] Failed to initialize listener: \(error)")
        }
    }

    private func handleNewConnection(_ connection: NWConnection) {
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self = self, let connection = connection else { return }
            switch state {
            case .ready:
                self.lock.lock()
                self.connections.append(connection)
                let count = self.connections.count
                self.lock.unlock()

                DispatchQueue.main.async {
                    self.delegate?.server(self, didChangeConnectionCount: count)
                }
                self.receive(on: connection)

            case .failed, .cancelled:
                self.lock.lock()
                self.connections.removeAll { $0 === connection }
                let count = self.connections.count
                self.lock.unlock()

                DispatchQueue.main.async {
                    self.delegate?.server(self, didChangeConnectionCount: count)
                }

            default:
                break
            }
        }

        connection.start(queue: queue)
    }

    private func receive(on connection: NWConnection) {
        connection.receiveMessage { [weak self, weak connection] content, context, isComplete, error in
            guard let self = self, let connection = connection else { return }

            if let error = error {
                print("[WebSocket Server] Receive error: \(error)")
                return
            }

            if let context = context,
               let metadata = context.protocolMetadata.first(where: { $0 is NWProtocolWebSocket.Metadata }) as? NWProtocolWebSocket.Metadata {
                switch metadata.opcode {
                case .text:
                    if let content = content, let jsonString = String(data: content, encoding: .utf8) {
                        self.processIncomingMessage(jsonString)
                    }
                case .close:
                    connection.cancel()
                    return
                default:
                    break
                }
            }

            self.receive(on: connection)
        }
    }

    private func processIncomingMessage(_ jsonString: String) {
        guard let data = jsonString.data(using: .utf8) else { return }
        do {
            let state = try JSONDecoder().decode(TrackState.self, from: data)
            DispatchQueue.main.async {
                self.delegate?.server(self, didReceiveTrackState: state)
            }
        } catch {
            print("[WebSocket Server] Failed to decode TrackState: \(error)")
        }
    }

    public func send(command: OutboundCommand) {
        queue.async { [weak self] in
            guard let self = self else { return }
            guard let data = try? JSONEncoder().encode(command) else { return }

            let metadata = NWProtocolWebSocket.Metadata(opcode: .text)
            let context = NWConnection.ContentContext(identifier: "commandContext", metadata: [metadata])

            self.lock.lock()
            let activeConnections = self.connections
            self.lock.unlock()

            for connection in activeConnections {
                connection.send(content: data, contentContext: context, isComplete: true, completion: .contentProcessed { error in
                    if let error = error {
                        print("[WebSocket Server] Send failed: \(error)")
                    }
                })
            }
        }
    }
}
