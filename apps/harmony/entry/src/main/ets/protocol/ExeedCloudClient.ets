import { EappSigningParams, ExeedSigning } from './ExeedSigning';
import {
  CloudSnapshot,
  CloudVehicleRecord,
  EappRequestPayload,
  ExeedProtocolConfig,
  ProtocolEnvironment,
  ProtocolError,
  ProtocolErrorKind,
  ProtocolHeaders,
  ProtocolRequest,
  ProtocolResponse,
  ProtocolTransport,
  SdkSession,
  TspRequestPayload,
  VinPayload
} from './ProtocolTypes';
import { SystemProtocolEnvironment } from './SystemProtocolEnvironment';
import { TokenTools } from './TokenTools';

type JsonObject = Record<string, Object | null>;

const PATH_VEH_LIST: string = '/user/app/user/v1/veh/list';
const PATH_SDK_REFRESH: string = '/user/app/user/v1/sdk/refreshToken';
const PATH_TSP_STATUS: string = '/eAppData/vehicleRealtimeData/getVehicleConditionData';
const SUCCESS_CODES: string[] = ['', '0', '200'];
const EAPP_AUTH_CODES: string[] = ['401', '999', '1001', 'A00002'];
const TSP_AUTH_CODES: string[] = ['999', '1001'];

/**
 * Transport-agnostic read-only client for the eApp gateway and NTSP/TSP
 * realtime-status endpoint. It never performs write operations.
 */
export class ExeedCloudClient {
  private readonly config: ExeedProtocolConfig;
  private readonly transport: ProtocolTransport;
  private readonly environment: ProtocolEnvironment;

  constructor(
    config: ExeedProtocolConfig,
    transport: ProtocolTransport,
    environment: ProtocolEnvironment = new SystemProtocolEnvironment()
  ) {
    this.config = config;
    this.transport = transport;
    this.environment = environment;
  }

  async fetchVehicles(eappToken: string): Promise<CloudVehicleRecord[]> {
    const body: Object | null = await this.eappCall(eappToken, PATH_VEH_LIST, '{}');
    let items: JsonObject[] = [];
    if (Array.isArray(body)) {
      items = body as JsonObject[];
    } else if (body !== null && typeof body === 'object') {
      const object = body as JsonObject;
      const rawList: Object | null = object['vehList'];
      if (rawList !== null && Array.isArray(rawList)) {
        items = rawList as JsonObject[];
      }
    } else {
      throw this.invalidResponse('eApp vehicle list body is missing');
    }

    const records: CloudVehicleRecord[] = [];
    for (let i = 0; i < items.length; i++) {
      const item: JsonObject = items[i];
      let vin: string | null = this.stringValue(item['vin']);
      if (vin === null) {
        vin = this.stringValue(item['VIN']);
      }
      if (vin !== null) {
        records.push(new CloudVehicleRecord(vin, item));
      }
    }
    return records;
  }

  async refreshSdkSession(eappToken: string): Promise<SdkSession> {
    const body: Object | null = await this.eappCall(eappToken, PATH_SDK_REFRESH, '{}');
    if (body === null || typeof body !== 'object' || Array.isArray(body)) {
      throw this.invalidResponse('SDK refresh body is missing');
    }
    const payload = body as JsonObject;
    const sdkToken: string | null = this.stringValue(payload['sdk_token']);
    if (sdkToken === null) {
      throw this.invalidResponse('sdk_token is missing');
    }
    const userIdValue: string | null = this.stringValue(payload['userId']);
    const session: SdkSession = {
      sdkToken: sdkToken,
      sdkRefreshToken: this.stringValue(payload['sdk_refresh_token']),
      userId: userIdValue === null ? '' : userIdValue,
      telephone: this.stringValue(payload['telephone']),
      ntspUserId: this.stringValue(payload['ntspUserId']),
      expiresAtEpochSeconds: TokenTools.jwtExpiryEpochSeconds(sdkToken)
    };
    return session;
  }

  async fetchStatus(vin: string, userId: string, sdkToken: string): Promise<CloudSnapshot> {
    this.validateTspConfig();
    const accessToken: string = TokenTools.normalizeToken(sdkToken);
    if (accessToken.length === 0) {
      throw new ProtocolError(ProtocolErrorKind.AUTH, 'missing_sdk_token', 'sdk_token is missing');
    }

    const vinObject: VinPayload = { vin: vin };
    const dataJson: string = JSON.stringify(vinObject);
    const timestamp: string = this.environment.nowMillis().toString();
    const nonce: string = this.environment.randomHex(16);
    const requestId: string = this.environment.randomAlphanumeric(32);
    const sign: string = await ExeedSigning.tspSign(
      this.config.tspAppId,
      dataJson,
      requestId,
      this.config.tspVersion,
      this.config.tspSecret,
      nonce,
      timestamp
    );
    const payload: TspRequestPayload = {
      appId: this.config.tspAppId,
      data: dataJson,
      requestId: requestId,
      version: this.config.tspVersion,
      sign: sign
    };
    const headers: ProtocolHeaders = {
      'Content-Type': 'application/json; charset=UTF8',
      'timestamp': timestamp,
      'nonce': nonce,
      'userId': userId,
      'access_token': accessToken
    };
    const url: string = this.trimmedBaseUrl(this.config.tspBaseUrl) + PATH_TSP_STATUS;
    const request: ProtocolRequest = {
      method: 'POST',
      url: url,
      headers: headers,
      body: JSON.stringify(payload)
    };
    const response: ProtocolResponse = await this.transport.send(request);
    const root: JsonObject = this.parseEnvelope(response, 'TSP');
    const codeValue: string | null = this.stringValue(root['resultCode']);
    const code: string = codeValue === null ? '' : codeValue;
    if (!SUCCESS_CODES.includes(code)) {
      if (TSP_AUTH_CODES.includes(code)) {
        throw new ProtocolError(ProtocolErrorKind.AUTH, code, `TSP authentication failed (${code})`);
      }
      throw new ProtocolError(ProtocolErrorKind.API, code, `TSP API failed (${code})`);
    }
    this.ensureHttpSuccess(response, 'TSP');

    const dataValue: Object | null = this.decodeEmbedded(root, 'data');
    if (dataValue === null || typeof dataValue !== 'object' || Array.isArray(dataValue)) {
      throw this.invalidResponse('TSP status payload is missing');
    }
    return new CloudSnapshot(dataValue as JsonObject);
  }

  private async eappCall(eappToken: string, apiCode: string, bodyJson: string): Promise<Object | null> {
    this.validateEappConfig();
    const token: string = TokenTools.normalizeToken(eappToken);
    if (token.length === 0) {
      throw new ProtocolError(ProtocolErrorKind.AUTH, 'missing_eapp_token', 'eApp token is missing');
    }

    const timestamp: string = this.environment.eappTimestamp();
    const randomstr: string = this.environment.randomHex(16);
    const transactionId: string = this.environment.eappTransactionId(this.config.eappAppId);
    const signingParams: EappSigningParams = {
      apiCode: apiCode,
      appId: this.config.eappAppId,
      randomstr: randomstr,
      timestamp: timestamp,
      transationid: transactionId
    };
    const sign: string = await ExeedSigning.eAppSign(signingParams, this.config.eappSecret);
    const payload: EappRequestPayload = {
      randomstr: randomstr,
      apiCode: apiCode,
      appId: this.config.eappAppId,
      sign: sign,
      transationid: transactionId,
      body: bodyJson,
      timestamp: timestamp
    };
    const headers: ProtocolHeaders = {
      'Content-Type': 'application/json; charset=utf-8',
      'Authorization': `Bearer ${token}`,
      'terminal-type': this.config.eappTerminalType,
      'enterpriseIdentity': this.config.eappEnterpriseIdentity,
      'source': this.config.eappSource,
      'app-version': this.config.eappAppVersion
    };
    const url: string = this.trimmedBaseUrl(this.config.eappBaseUrl) + apiCode;
    const request: ProtocolRequest = {
      method: 'POST',
      url: url,
      headers: headers,
      body: JSON.stringify(payload)
    };
    const response: ProtocolResponse = await this.transport.send(request);
    const root: JsonObject = this.parseEnvelope(response, 'eApp');
    let code: string | null = this.stringValue(root['errorCode']);
    if (code === null) {
      code = this.stringValue(root['code']);
    }
    const codeText: string = code === null ? '' : code;
    if (!SUCCESS_CODES.includes(codeText)) {
      if (EAPP_AUTH_CODES.includes(codeText)) {
        throw new ProtocolError(ProtocolErrorKind.AUTH, codeText, `eApp authentication failed (${codeText})`);
      }
      throw new ProtocolError(ProtocolErrorKind.API, codeText, `eApp API failed (${codeText})`);
    }
    this.ensureHttpSuccess(response, 'eApp');
    return this.decodeEmbedded(root, 'body');
  }

  private parseEnvelope(response: ProtocolResponse, label: string): JsonObject {
    try {
      const parsed: Object = JSON.parse(response.body) as Object;
      if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
        return parsed as JsonObject;
      }
    } catch {
    }
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw new ProtocolError(
        ProtocolErrorKind.HTTP,
        response.statusCode.toString(),
        `${label} returned HTTP ${response.statusCode}`
      );
    }
    throw this.invalidResponse(`${label} response is not valid JSON`);
  }

  private decodeEmbedded(root: JsonObject, key: string): Object | null {
    const value: Object | null = root[key];
    if (value === null || value === undefined) {
      return null;
    }
    if (typeof value !== 'string') {
      return value;
    }
    const text: string = value.trim();
    if (text.length === 0) {
      return null;
    }
    try {
      return JSON.parse(text) as Object;
    } catch {
      throw this.invalidResponse(`${key} is not valid JSON`);
    }
  }

  private stringValue(value: Object | null | undefined): string | null {
    if (value === null || value === undefined) {
      return null;
    }
    if (typeof value === 'string') {
      return value;
    }
    if (typeof value === 'number' || typeof value === 'boolean') {
      return `${value}`;
    }
    return null;
  }

  private validateEappConfig(): void {
    if (this.config.eappBaseUrl.trim().length === 0 ||
      this.config.eappAppId.trim().length === 0 ||
      this.config.eappSecret.trim().length === 0) {
      throw new ProtocolError(
        ProtocolErrorKind.CONFIGURATION,
        'eapp_config',
        'eApp protocol configuration is incomplete'
      );
    }
  }

  private validateTspConfig(): void {
    if (this.config.tspBaseUrl.trim().length === 0 ||
      this.config.tspAppId.trim().length === 0 ||
      this.config.tspSecret.trim().length === 0) {
      throw new ProtocolError(
        ProtocolErrorKind.CONFIGURATION,
        'tsp_config',
        'TSP protocol configuration is incomplete'
      );
    }
  }

  private ensureHttpSuccess(response: ProtocolResponse, label: string): void {
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw new ProtocolError(
        ProtocolErrorKind.HTTP,
        response.statusCode.toString(),
        `${label} returned HTTP ${response.statusCode}`
      );
    }
  }

  private trimmedBaseUrl(value: string): string {
    let result: string = value;
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  private invalidResponse(message: string): ProtocolError {
    return new ProtocolError(ProtocolErrorKind.INVALID_RESPONSE, null, message);
  }
}
