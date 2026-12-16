import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

export interface EappSigningParams {
  apiCode: string;
  appId: string;
  randomstr: string;
  timestamp: string;
  transationid: string;
}

/**
 * Request signing primitives for the EXEED eApp gateway and NTSP/TSP gateway.
 *
 * The algorithms mirror the read-only protocol notes from EXEED-Ha. All
 * vectors in the repository are synthetic; protocol credentials are injected
 * at build or runtime and never belong in source control.
 */
export class ExeedSigning {
  static async eAppSign(params: EappSigningParams, secret: string): Promise<string> {
    const entries: [string, string][] = [
      ['apiCode', params.apiCode],
      ['appId', params.appId],
      ['randomstr', params.randomstr],
      ['timestamp', params.timestamp],
      ['transationid', params.transationid]
    ];
    entries.sort((left: [string, string], right: [string, string]): number => {
      if (left[0] < right[0]) {
        return -1;
      }
      if (left[0] > right[0]) {
        return 1;
      }
      return 0;
    });
    const canonical: string = entries
      .map((entry: [string, string]): string => `${entry[0]}=${entry[1]}`)
      .join('&');
    const preimage: string = `${canonical}&secretKey=${secret}`;
    const md = cryptoFramework.createMd('SHA256');
    await md.update({ data: new util.TextEncoder().encodeInto(preimage) });
    const digest: Uint8Array = (await md.digest()).data;
    return new util.Base64Helper().encodeToStringSync(digest).toUpperCase();
  }

  static async tspSign(
    appId: string,
    data: string,
    requestId: string,
    version: string,
    secret: string,
    nonce: string,
    timestamp: string
  ): Promise<string> {
    const preimage: string = `appId=${appId}&data=${data}&requestId=${requestId}` +
      `&version=${version}&secretKey=${secret}&nonce=${nonce}&timestamp=${timestamp}`;
    const mac = cryptoFramework.createMac('SHA256');
    const key = await cryptoFramework.createSymKeyGenerator('HMAC|SHA256').convertKey({
      data: new util.TextEncoder().encodeInto(secret)
    });
    await mac.init(key);
    await mac.update({ data: new util.TextEncoder().encodeInto(preimage) });
    const result: Uint8Array = (await mac.doFinal()).data;
    return new util.Base64Helper().encodeToStringSync(result).toUpperCase();
  }
}
