import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { ProtocolEnvironment } from './ProtocolTypes';

function pad2(value: number): string {
  return value.toString().padStart(2, '0');
}

function localSeconds(date: Date): string {
  return `${date.getFullYear()}${pad2(date.getMonth() + 1)}${pad2(date.getDate())}` +
    `${pad2(date.getHours())}${pad2(date.getMinutes())}${pad2(date.getSeconds())}`;
}

export class SystemProtocolEnvironment implements ProtocolEnvironment {
  eappTimestamp(): string {
    const now: Date = new Date();
    const millis: number = now.getMilliseconds();
    return localSeconds(now) + millis.toString().padStart(3, '0');
  }

  eappTransactionId(appId: string): string {
    const seconds: string = localSeconds(new Date());
    const bytes: Uint8Array = cryptoFramework.createRandom().generateRandomSync(7).data;
    let digits: string = '';
    for (let i = 0; i < bytes.length; i++) {
      digits += (bytes[i] % 10).toString();
    }
    return appId + seconds + digits;
  }

  randomHex(byteCount: number): string {
    const bytes: Uint8Array = cryptoFramework.createRandom().generateRandomSync(byteCount).data;
    let result: string = '';
    for (let i = 0; i < bytes.length; i++) {
      result += bytes[i].toString(16).padStart(2, '0');
    }
    return result;
  }

  randomAlphanumeric(length: number): string {
    const alphabet: string = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const bytes: Uint8Array = cryptoFramework.createRandom().generateRandomSync(length).data;
    let result: string = '';
    for (let i = 0; i < bytes.length; i++) {
      result += alphabet.charAt(bytes[i] % alphabet.length);
    }
    return result;
  }

  nowMillis(): number {
    return Date.now();
  }
}
