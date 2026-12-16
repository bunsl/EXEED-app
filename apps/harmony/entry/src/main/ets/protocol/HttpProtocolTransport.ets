import { http } from '@kit.NetworkKit';
import {
  ProtocolError,
  ProtocolErrorKind,
  ProtocolRequest,
  ProtocolResponse,
  ProtocolTransport
} from './ProtocolTypes';

/**
 * HarmonyOS HTTP transport. Cache, proxy and redirects are disabled so
 * credentials are not retained or forwarded to another host.
 */
export class HttpProtocolTransport implements ProtocolTransport {
  async send(request: ProtocolRequest): Promise<ProtocolResponse> {
    const httpRequest = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: request.method === 'GET' ? http.RequestMethod.GET : http.RequestMethod.POST,
      header: request.headers,
      expectDataType: http.HttpDataType.STRING,
      usingCache: false,
      usingProxy: false,
      maxRedirects: 0,
      connectTimeout: 15000,
      readTimeout: 30000,
      extraData: request.body
    };
    try {
      const response = await httpRequest.request(request.url, options);
      const body: string = typeof response.result === 'string'
        ? response.result
        : JSON.stringify(response.result);
      return {
        statusCode: response.responseCode,
        body: body
      };
    } catch {
      throw new ProtocolError(ProtocolErrorKind.HTTP, null, 'Network request failed');
    } finally {
      httpRequest.destroy();
    }
  }
}
