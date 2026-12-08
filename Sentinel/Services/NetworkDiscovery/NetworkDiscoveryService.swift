import CryptoKit
import Foundation
import Network

enum DiscoveryEvent: Sendable {
    case state(String)
    case device(NetworkDevice)
    case warning(String)
}

protocol NetworkDiscovering: Sendable {
    func scan(duration: Duration) -> AsyncThrowingStream<DiscoveryEvent, Error>
    func cancel() async
}

final class BonjourNetworkDiscoveryService: NetworkDiscovering, @unchecked Sendable {
    private let queue = DispatchQueue(label: "org.sentinel.network-discovery", qos: .utility)
    private let lock = NSLock()
    private var browsers: [NWBrowser] = []
    private let serviceTypes = ["_http._tcp", "_https._tcp", "_rtsp._tcp", "_airplay._tcp", "_googlecast._tcp", "_ipp._tcp"]

    func scan(duration: Duration = .seconds(15)) -> AsyncThrowingStream<DiscoveryEvent, Error> {
        AsyncThrowingStream { continuation in
            self.cancelSynchronously()
            let browsers = self.serviceTypes.map { type -> NWBrowser in
                let browser = NWBrowser(for: .bonjour(type: type, domain: nil), using: .tcp)
                browser.stateUpdateHandler = { state in
                    switch state {
                    case .ready: continuation.yield(.state("Browsing \(type)"))
                    case .failed(let error): continuation.yield(.warning(error.localizedDescription))
                    case .waiting(let error): continuation.yield(.warning(error.localizedDescription))
                    case .cancelled: break
                    default: break
                    }
                }
                browser.browseResultsChangedHandler = { results, _ in
                    for result in results.prefix(250) {
                        guard case let .service(name, discoveredType, domain, _) = result.endpoint else { continue }
                        let safeName = String(name.prefix(255))
                        let safeType = String(discoveredType.prefix(100))
                        let identity = "\(safeName)|\(safeType)|\(domain)"
                        let stableID = UUID.v5(namespace: .sentinelDiscovery, name: identity)
                        continuation.yield(.device(NetworkDevice(
                            id: stableID,
                            hostName: safeName,
                            advertisedServices: [safeType],
                            discoverySources: [.bonjour]
                        )))
                    }
                }
                browser.start(queue: self.queue)
                return browser
            }
            self.lock.withLock { self.browsers = browsers }

            let timeout = Task {
                do {
                    try await Task.sleep(for: duration)
                    guard !Task.isCancelled else { return }
                    self.cancelSynchronously()
                    continuation.finish()
                } catch {
                    self.cancelSynchronously()
                    continuation.finish()
                }
            }
            continuation.onTermination = { @Sendable _ in
                timeout.cancel()
                self.cancelSynchronously()
            }
        }
    }

    func cancel() async { cancelSynchronously() }

    private func cancelSynchronously() {
        let active = lock.withLock {
            let value = browsers
            browsers.removeAll()
            return value
        }
        active.forEach { $0.cancel() }
    }
}

private extension UUID {
    static let sentinelDiscovery = UUID(uuid: (
        0xD7, 0xFD, 0x2F, 0x34, 0x1B, 0x96, 0x4C, 0x72,
        0xAC, 0x23, 0x4B, 0x12, 0xB4, 0x66, 0x7E, 0xF1
    ))

    static func v5(namespace: UUID, name: String) -> UUID {
        // Deterministic local identity based on SHA-256, with UUID version/variant bits.
        let bytes = withUnsafeBytes(of: namespace.uuid) { Data($0) } + Data(name.utf8)
        var digest = Array(SHA256.hash(data: bytes).prefix(16))
        digest[6] = (digest[6] & 0x0F) | 0x50
        digest[8] = (digest[8] & 0x3F) | 0x80
        return UUID(uuid: (
            digest[0], digest[1], digest[2], digest[3], digest[4], digest[5], digest[6], digest[7],
            digest[8], digest[9], digest[10], digest[11], digest[12], digest[13], digest[14], digest[15]
        ))
    }
}
