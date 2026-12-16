import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { TokenStore } from './TokenStore';

interface AssetError {
  code: number;
}

/**
 * Stores the imported eApp token in HarmonyOS Asset Store Kit, the system
 * service for short secrets such as tokens and passwords.
 */
export class AssetTokenStore implements TokenStore {
  private readonly alias: string = 'exeed.session.eapp_token';
  private readonly encoder: util.TextEncoder = new util.TextEncoder();
  private readonly decoder: util.TextDecoder = new util.TextDecoder();

  private aliasBytes(): Uint8Array {
    return this.encoder.encodeInto(this.alias);
  }

  async saveToken(token: string): Promise<void> {
    const attributes: asset.AssetMap = new Map();
    attributes.set(asset.Tag.ALIAS, this.aliasBytes());
    attributes.set(asset.Tag.SECRET, this.encoder.encodeInto(token));
    attributes.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    try {
      await asset.add(attributes);
    } catch (error) {
      const code: number = (error as AssetError).code;
      if (code !== 24000003) {
        throw new Error(`Asset Store add failed: ${code}`);
      }
      const query: asset.AssetMap = new Map();
      query.set(asset.Tag.ALIAS, this.aliasBytes());
      const update: asset.AssetMap = new Map();
      update.set(asset.Tag.SECRET, this.encoder.encodeInto(token));
      try {
        await asset.update(query, update);
      } catch (updateError) {
        throw new Error(`Asset Store update failed: ${(updateError as AssetError).code}`);
      }
    }
  }

  async loadToken(): Promise<string | null> {
    const query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, this.aliasBytes());
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    try {
      const results: asset.AssetMap[] = await asset.query(query);
      if (results.length === 0) {
        return null;
      }
      const secret: asset.Value | undefined = results[0].get(asset.Tag.SECRET);
      if (secret instanceof Uint8Array) {
        return this.decoder.decodeToString(secret);
      }
      return null;
    } catch {
      return null;
    }
  }

  async clearToken(): Promise<void> {
    const query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, this.aliasBytes());
    try {
      await asset.remove(query);
    } catch (error) {
      const code: number = (error as AssetError).code;
      if (code !== 24000002) {
        throw new Error(`Asset Store remove failed: ${code}`);
      }
    }
  }
}
