import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { DataSourceMode } from './DataSourceMode';

export class DataSourcePreferences {
  private readonly store: preferences.Preferences;

  constructor(context: common.UIAbilityContext) {
    this.store = preferences.getPreferencesSync(context, { name: 'exeed_data_source' });
  }

  getMode(): DataSourceMode {
    const value: string = this.store.getSync('mode', 'demo') as string;
    return value === 'cloud' ? DataSourceMode.CLOUD : DataSourceMode.DEMO;
  }

  setMode(mode: DataSourceMode): void {
    this.store.putSync('mode', mode === DataSourceMode.CLOUD ? 'cloud' : 'demo');
    this.store.flushSync();
  }

  getAutoRefresh(): boolean {
    return this.store.getSync('auto_refresh', true) as boolean;
  }

  setAutoRefresh(enabled: boolean): void {
    this.store.putSync('auto_refresh', enabled);
    this.store.flushSync();
  }

  getThemeMode(): string {
    return this.store.getSync('theme_mode', 'auto') as string;
  }

  setThemeMode(value: string): void {
    this.store.putSync('theme_mode', value);
    this.store.flushSync();
  }
}
