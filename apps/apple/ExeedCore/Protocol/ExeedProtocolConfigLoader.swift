import Foundation

/// Reads app-level protocol parameters injected into Info.plist at build time.
/// Missing or blank required values disable cloud mode.
public enum ExeedProtocolConfigLoader {
    public static func fromBundle(_ bundle: Bundle = .main) -> ExeedProtocolConfig? {
        fromInfoDictionary(bundle.infoDictionary ?? [:])
    }

    public static func fromInfoDictionary(_ info: [String: Any]) -> ExeedProtocolConfig? {
        let eappAppId = string(info["ExeedEAppAppId"])
        let eappSecret = string(info["ExeedEAppSecret"])
        let tspAppId = string(info["ExeedTspAppId"])
        let tspSecret = string(info["ExeedTspSecret"])
        guard !eappAppId.isEmpty, !eappSecret.isEmpty,
              !tspAppId.isEmpty, !tspSecret.isEmpty else {
            return nil
        }

        let rawEappBase = string(info["ExeedEAppBaseUrl"])
        let rawTspBase = string(info["ExeedTspBaseUrl"])
        return ExeedProtocolConfig(
            eappAppId: eappAppId,
            eappSecret: eappSecret,
            tspAppId: tspAppId,
            tspSecret: tspSecret,
            eappBaseUrl: rawEappBase.isEmpty
                ? "https://eapp-gw.lionaitech.com"
                : rawEappBase,
            tspBaseUrl: rawTspBase.isEmpty
                ? "https://cloudrivechery.mychery.com"
                : rawTspBase
        )
    }

    private static func string(_ value: Any?) -> String {
        guard let string = value as? String else {
            return ""
        }
        return string.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
