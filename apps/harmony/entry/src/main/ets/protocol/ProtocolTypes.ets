export class ExeedProtocolConfig {
  eappAppId: string;
  eappSecret: string;
  tspAppId: string;
  tspSecret: string;
  eappBaseUrl: string = 'https://eapp-gw.lionaitech.com';
  tspBaseUrl: string = 'https://cloudrivechery.mychery.com';
  eappAppVersion: string = '2.1.1';
  eappSource: string = 'EXEED';
  eappTerminalType: string = 'android';
  eappEnterpriseIdentity: string = '1';
  tspVersion: string = '0100';

  constructor(eappAppId: string, eappSecret: string, tspAppId: string, tspSecret: string) {
    this.eappAppId = eappAppId;
    this.eappSecret = eappSecret;
    this.tspAppId = tspAppId;
    this.tspSecret = tspSecret;
  }
}

export interface ProtocolRequest {
  method: string;
  url: string;
  headers: Record<string, string>;
  body: string;
}

export interface ProtocolResponse {
  statusCode: number;
  body: string;
}

export interface ProtocolTransport {
  send(request: ProtocolRequest): Promise<ProtocolResponse>;
}

export interface ProtocolEnvironment {
  eappTimestamp(): string;

  eappTransactionId(appId: string): string;

  randomHex(byteCount: number): string;

  randomAlphanumeric(length: number): string;

  nowMillis(): number;
}

export enum ProtocolErrorKind {
  CONFIGURATION = 'configuration',
  AUTH = 'auth',
  API = 'api',
  HTTP = 'http',
  INVALID_RESPONSE = 'invalidResponse'
}

export class ProtocolError extends Error {
  kind: ProtocolErrorKind;
  code: string | null;

  constructor(kind: ProtocolErrorKind, code: string | null, message: string) {
    super(message);
    this.kind = kind;
    this.code = code;
  }
}

export interface SdkSession {
  sdkToken: string;
  sdkRefreshToken: string | null;
  userId: string;
  telephone: string | null;
  ntspUserId: string | null;
  expiresAtEpochSeconds: number | null;
}

export class CloudVehicleRecord {
  vin: string;
  raw: Record<string, Object | null>;

  constructor(vin: string, raw: Record<string, Object | null>) {
    this.vin = vin;
    this.raw = raw;
  }
}

export class CloudSnapshot {
  raw: Record<string, Object | null>;

  constructor(raw: Record<string, Object | null>) {
    this.raw = raw;
  }
}
