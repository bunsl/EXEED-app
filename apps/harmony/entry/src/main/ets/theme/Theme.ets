export enum AppThemeMode {
  DARK = 'dark',
  LIGHT = 'light',
  AUTO = 'auto'
}

export function themeModeFromStorage(value: string): AppThemeMode {
  if (value === 'dark') {
    return AppThemeMode.DARK;
  }
  if (value === 'light') {
    return AppThemeMode.LIGHT;
  }
  return AppThemeMode.AUTO;
}

export function themeModeLabel(mode: AppThemeMode): string {
  if (mode === AppThemeMode.DARK) {
    return '深色';
  }
  if (mode === AppThemeMode.LIGHT) {
    return '白天';
  }
  return '自动';
}

export function currentMinuteOfDay(): number {
  const now: Date = new Date();
  return now.getHours() * 60 + now.getMinutes();
}

export interface ThemePaletteValues {
  background: string;
  surface: string;
  surfaceLow: string;
  surfaceHigh: string;
  heroTop: string;
  noticeBg: string;
  line: string;
  lineStrong: string;
  textPrimary: string;
  textMuted: string;
  textFaint: string;
  accent: string;
  accentBlue: string;
  accentSoft: string;
  accentBorder: string;
  accentBlueSoft: string;
  warn: string;
  warnSoft: string;
  warnBorder: string;
  onAccent: string;
  onWarn: string;
  transparent: string;
}

export class ThemePalette {
  background: string = '';
  surface: string = '';
  surfaceLow: string = '';
  surfaceHigh: string = '';
  heroTop: string = '';
  noticeBg: string = '';
  line: string = '';
  lineStrong: string = '';
  textPrimary: string = '';
  textMuted: string = '';
  textFaint: string = '';
  accent: string = '';
  accentBlue: string = '';
  accentSoft: string = '';
  accentBorder: string = '';
  accentBlueSoft: string = '';
  warn: string = '';
  warnSoft: string = '';
  warnBorder: string = '';
  onAccent: string = '';
  onWarn: string = '';
  transparent: string = '';

  constructor(values: ThemePaletteValues) {
    this.background = values.background;
    this.surface = values.surface;
    this.surfaceLow = values.surfaceLow;
    this.surfaceHigh = values.surfaceHigh;
    this.heroTop = values.heroTop;
    this.noticeBg = values.noticeBg;
    this.line = values.line;
    this.lineStrong = values.lineStrong;
    this.textPrimary = values.textPrimary;
    this.textMuted = values.textMuted;
    this.textFaint = values.textFaint;
    this.accent = values.accent;
    this.accentBlue = values.accentBlue;
    this.accentSoft = values.accentSoft;
    this.accentBorder = values.accentBorder;
    this.accentBlueSoft = values.accentBlueSoft;
    this.warn = values.warn;
    this.warnSoft = values.warnSoft;
    this.warnBorder = values.warnBorder;
    this.onAccent = values.onAccent;
    this.onWarn = values.onWarn;
    this.transparent = values.transparent;
  }

  withAccent(accent: string, accentSoft: string, accentBorder: string, onAccent: string): ThemePalette {
    return new ThemePalette({
      background: this.background,
      surface: this.surface,
      surfaceLow: this.surfaceLow,
      surfaceHigh: this.surfaceHigh,
      heroTop: this.heroTop,
      noticeBg: this.noticeBg,
      line: this.line,
      lineStrong: this.lineStrong,
      textPrimary: this.textPrimary,
      textMuted: this.textMuted,
      textFaint: this.textFaint,
      accent: accent,
      accentBlue: this.accentBlue,
      accentSoft: accentSoft,
      accentBorder: accentBorder,
      accentBlueSoft: this.accentBlueSoft,
      warn: this.warn,
      warnSoft: this.warnSoft,
      warnBorder: this.warnBorder,
      onAccent: onAccent,
      onWarn: this.onWarn,
      transparent: this.transparent
    });
  }
}

export const DARK_THEME: ThemePalette = new ThemePalette({
  background: '#05080B',
  surface: '#0C1319',
  surfaceLow: '#0A1015',
  surfaceHigh: '#101A22',
  heroTop: '#0E171E',
  noticeBg: '#0A1318',
  line: '#1D2429',
  lineStrong: '#2E3439',
  textPrimary: '#E9F1F6',
  textMuted: '#8799A6',
  textFaint: '#70828F',
  accent: '#00E5C0',
  accentBlue: '#3AA8FF',
  accentSoft: '#0A2E2F',
  accentBorder: '#094843',
  accentBlueSoft: '#122535',
  warn: '#FFB02E',
  warnSoft: '#27241B',
  warnBorder: '#503F1F',
  onAccent: '#03231D',
  onWarn: '#2B1900',
  transparent: '#00000000'
});

export const LIGHT_THEME: ThemePalette = new ThemePalette({
  background: '#F2F6F8',
  surface: '#FFFFFF',
  surfaceLow: '#F8FBFC',
  surfaceHigh: '#E7EEF2',
  heroTop: '#EAF2F5',
  noticeBg: '#EAF2F5',
  line: '#DCE4E9',
  lineStrong: '#C8D3DA',
  textPrimary: '#0E1A22',
  textMuted: '#4F6070',
  textFaint: '#62717F',
  accent: '#006F64',
  accentBlue: '#0B5FA9',
  accentSoft: '#E3F0EE',
  accentBorder: '#9BC7C1',
  accentBlueSoft: '#E5EFF9',
  warn: '#994A00',
  warnSoft: '#F7EADF',
  warnBorder: '#D9B28F',
  onAccent: '#FFFFFF',
  onWarn: '#FFFFFF',
  transparent: '#00000000'
});

export function resolveThemePalette(
  mode: AppThemeMode,
  batterySoc: number | null,
  minuteOfDay: number
): ThemePalette {
  let base: ThemePalette = DARK_THEME;
  if (mode === AppThemeMode.LIGHT) {
    base = LIGHT_THEME;
  } else if (mode === AppThemeMode.AUTO) {
    base = (minuteOfDay >= 360 && minuteOfDay < 1080) ? LIGHT_THEME : DARK_THEME;
  }
  if (mode !== AppThemeMode.AUTO || batterySoc === null) {
    return base;
  }
  const isDark: boolean = base.background === DARK_THEME.background;
  if (batterySoc >= 60) {
    return isDark
      ? base.withAccent('#00E5C0', '#0A2E2F', '#094843', '#03231D')
      : base.withAccent('#006F64', '#E3F0EE', '#9BC7C1', '#FFFFFF');
  }
  if (batterySoc >= 30) {
    return isDark
      ? base.withAccent('#3AA8FF', '#122535', '#1A4B74', '#03231D')
      : base.withAccent('#0B5FA9', '#E5EFF9', '#A8C8E4', '#FFFFFF');
  }
  return isDark
    ? base.withAccent('#FFB02E', '#27241B', '#503F1F', '#2B1900')
    : base.withAccent('#994A00', '#F7EADF', '#D9B28F', '#FFFFFF');
}
