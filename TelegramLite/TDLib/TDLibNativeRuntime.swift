import Darwin
import Foundation

enum TDLibNativeRuntimeError: LocalizedError {
    case libraryNotFound([String])
    case symbolMissing(String)
    case createClientFailed

    var errorDescription: String? {
        switch self {
        case .libraryNotFound(let searched):
            return "Could not load TDLib. Embed TDLib.xcframework or libtdjson.dylib in the app target. Searched: \(searched.joined(separator: ", "))"
        case .symbolMissing(let name):
            return "Loaded TDLib, but the required symbol \(name) was not found."
        case .createClientFailed:
            return "TDLib failed to create a JSON client."
        }
    }
}

final class TDLibNativeRuntime: @unchecked Sendable {
    typealias CreateFunction = @convention(c) () -> UnsafeMutableRawPointer?
    typealias SendFunction = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> Void
    typealias ReceiveFunction = @convention(c) (UnsafeMutableRawPointer?, Double) -> UnsafePointer<CChar>?
    typealias ExecuteFunction = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> UnsafePointer<CChar>?
    typealias DestroyFunction = @convention(c) (UnsafeMutableRawPointer?) -> Void

    let create: CreateFunction
    let send: SendFunction
    let receive: ReceiveFunction
    let execute: ExecuteFunction
    let destroy: DestroyFunction

    private let handle: UnsafeMutableRawPointer

    private init(
        handle: UnsafeMutableRawPointer,
        create: @escaping CreateFunction,
        send: @escaping SendFunction,
        receive: @escaping ReceiveFunction,
        execute: @escaping ExecuteFunction,
        destroy: @escaping DestroyFunction
    ) {
        self.handle = handle
        self.create = create
        self.send = send
        self.receive = receive
        self.execute = execute
        self.destroy = destroy
    }

    static func load(bundle: Bundle = .main) throws -> TDLibNativeRuntime {
        let candidates = libraryCandidates(bundle: bundle)
        for candidate in candidates {
            guard let handle = dlopen(candidate, RTLD_NOW) else { continue }
            return try TDLibNativeRuntime(
                handle: handle,
                create: symbol("td_json_client_create", in: handle),
                send: symbol("td_json_client_send", in: handle),
                receive: symbol("td_json_client_receive", in: handle),
                execute: symbol("td_json_client_execute", in: handle),
                destroy: symbol("td_json_client_destroy", in: handle)
            )
        }

        throw TDLibNativeRuntimeError.libraryNotFound(candidates)
    }

    private static func symbol<T>(_ name: String, in handle: UnsafeMutableRawPointer) throws -> T {
        guard let rawSymbol = dlsym(handle, name) else {
            throw TDLibNativeRuntimeError.symbolMissing(name)
        }
        return unsafeBitCast(rawSymbol, to: T.self)
    }

    private static func libraryCandidates(bundle: Bundle) -> [String] {
        var candidates: [String] = []

        if let privateFrameworksURL = bundle.privateFrameworksURL {
            candidates.append(privateFrameworksURL.appendingPathComponent("tdjson.framework/tdjson").path)
            candidates.append(privateFrameworksURL.appendingPathComponent("TDLib.framework/TDLib").path)
            candidates.append(privateFrameworksURL.appendingPathComponent("libtdjson.dylib").path)
        }

        if let frameworksURL = bundle.builtInPlugInsURL?.deletingLastPathComponent().appendingPathComponent("Frameworks") {
            candidates.append(frameworksURL.appendingPathComponent("tdjson.framework/tdjson").path)
            candidates.append(frameworksURL.appendingPathComponent("TDLib.framework/TDLib").path)
        }

        if let bundledDylib = bundle.path(forResource: "libtdjson", ofType: "dylib") {
            candidates.append(bundledDylib)
        }

        candidates.append("libtdjson.dylib")
        candidates.append("tdjson")

        return Array(NSOrderedSet(array: candidates)) as? [String] ?? candidates
    }
}

final class TDLibJSONNativeClient: @unchecked Sendable {
    private let runtime: TDLibNativeRuntime
    private let client: UnsafeMutableRawPointer

    init(runtime: TDLibNativeRuntime) throws {
        guard let client = runtime.create() else {
            throw TDLibNativeRuntimeError.createClientFailed
        }
        self.runtime = runtime
        self.client = client
    }

    deinit {
        runtime.destroy(client)
    }

    func send(_ request: String) {
        request.withCString { pointer in
            runtime.send(client, pointer)
        }
    }

    func receive(timeout: Double) -> String? {
        guard let response = runtime.receive(client, timeout) else {
            return nil
        }
        return String(cString: response)
    }
}
