import Foundation

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    @objc func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

/// URLSession transport for the read-only client. Redirects and cookies are
/// disabled so credentials are never forwarded to another host.
public final class URLSessionProtocolTransport: ProtocolTransport {
    private let session: URLSession
    private let redirectDelegate: NoRedirectDelegate

    public init(timeout: TimeInterval = 30) {
        let delegate = NoRedirectDelegate()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpShouldUsePipelining = false
        configuration.timeoutIntervalForRequest = timeout
        redirectDelegate = delegate
        session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
    }

    public func send(_ request: ProtocolRequest) async throws -> ProtocolResponse {
        guard let url = URL(string: request.url) else {
            throw ProtocolError(
                kind: .configuration,
                code: "invalid_url",
                message: "Invalid protocol URL"
            )
        }
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method
        urlRequest.timeoutInterval = 30
        for (name, value) in request.headers {
            urlRequest.setValue(value, forHTTPHeaderField: name)
        }
        if let body = request.body {
            urlRequest.httpBody = Data(body.utf8)
        }

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProtocolError(kind: .http, code: nil, message: "Non-HTTP response")
        }
        return ProtocolResponse(
            statusCode: httpResponse.statusCode,
            body: String(decoding: data, as: UTF8.self)
        )
    }
}
