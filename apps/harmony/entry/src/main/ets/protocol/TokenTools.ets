import { util } from '@kit.ArkTS';

interface JwtPayload {
  exp?: number;
}

/**
 * Local token helpers. They read token metadata without verifying a signature;
 * only the upstream service can validate the token itself.
 */
export class TokenTools {
  static normalizeToken(raw?: string): string {
    let value: string = raw !== undefined ? raw.trim() : '';
    while (true) {
      const before: string = value;
      value = value.trim().replace(/^["']+|["']+$/g, '');
      if (value.toLowerCase().startsWith('bearer')) {
        value = value.substring('bearer'.length).trim();
      }
      if (value === before) {
        return value;
      }
    }
  }

  static jwtExpiryEpochSeconds(token?: string): number | null {
    const normalized: string = TokenTools.normalizeToken(token);
    const raw: string = normalized.startsWith('NTSP') ? normalized.substring(4) : normalized;
    const parts: string[] = raw.split('.');
    if (parts.length < 2 || parts[1].length === 0) {
      return null;
    }

    let encoded: string = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const remainder: number = encoded.length % 4;
    if (remainder > 0) {
      encoded += '='.repeat(4 - remainder);
    }

    try {
      const bytes: Uint8Array = new util.Base64Helper().decodeSync(encoded);
      const payload: string = new util.TextDecoder().decodeToString(bytes);
      const parsed: JwtPayload = JSON.parse(payload) as JwtPayload;
      if (typeof parsed.exp === 'number') {
        return parsed.exp;
      }
      return null;
    } catch {
      return null;
    }
  }

  static needsRefresh(
    token: string | undefined,
    nowEpochSeconds: number,
    marginSeconds: number = 3600
  ): boolean {
    const expiry: number | null = TokenTools.jwtExpiryEpochSeconds(token);
    if (expiry === null) {
      return true;
    }
    return expiry - marginSeconds <= nowEpochSeconds;
  }
}
