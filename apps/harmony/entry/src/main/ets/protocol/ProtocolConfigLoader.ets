import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { ExeedProtocolConfig } from './ProtocolTypes';

interface ProtocolConfigFile {
  eappAppId?: string;
  eappSecret?: string;
  tspAppId?: string;
  tspSecret?: string;
  eappBaseUrl?: string;
  tspBaseUrl?: string;
}

/**
 * Reads app-level protocol parameters from resources/rawfile/protocol_config.json.
 * The real file is not committed; copying protocol_config.example.json and
 * filling it enables cloud mode for a local/release build.
 */
export class ProtocolConfigLoader {
  static load(context: common.UIAbilityContext): ExeedProtocolConfig | null {
    try {
      const bytes: Uint8Array = context.resourceManager.getRawFileContentSync('protocol_config.json');
      const text: string = new util.TextDecoder().decodeToString(bytes);
      const parsed: ProtocolConfigFile = JSON.parse(text) as ProtocolConfigFile;
      const eappAppId: string = parsed.eappAppId !== undefined ? parsed.eappAppId.trim() : '';
      const eappSecret: string = parsed.eappSecret !== undefined ? parsed.eappSecret.trim() : '';
      const tspAppId: string = parsed.tspAppId !== undefined ? parsed.tspAppId.trim() : '';
      const tspSecret: string = parsed.tspSecret !== undefined ? parsed.tspSecret.trim() : '';
      if (eappAppId.length === 0 || eappSecret.length === 0 ||
        tspAppId.length === 0 || tspSecret.length === 0) {
        return null;
      }
      const config: ExeedProtocolConfig = new ExeedProtocolConfig(
        eappAppId,
        eappSecret,
        tspAppId,
        tspSecret
      );
      if (parsed.eappBaseUrl !== undefined && parsed.eappBaseUrl.trim().length > 0) {
        config.eappBaseUrl = parsed.eappBaseUrl.trim();
      }
      if (parsed.tspBaseUrl !== undefined && parsed.tspBaseUrl.trim().length > 0) {
        config.tspBaseUrl = parsed.tspBaseUrl.trim();
      }
      return config;
    } catch {
      return null;
    }
  }
}
