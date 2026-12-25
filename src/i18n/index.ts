import { ar } from './ar';
import { en } from './en';

export const LOCALES = ['en', 'ar'] as const;
export type Locale = (typeof LOCALES)[number];
export const DEFAULT_LOCALE: Locale = 'en';

export const dictionaries: Record<Locale, Record<string, string>> = { en, ar };

export function isLocale(value: unknown): value is Locale {
  return typeof value === 'string' && (LOCALES as readonly string[]).includes(value);
}

export function dirFor(locale: Locale): 'ltr' | 'rtl' {
  return locale === 'ar' ? 'rtl' : 'ltr';
}

export function localeTag(locale: Locale): string {
  return locale === 'ar' ? 'ar-EG' : 'en-EG';
}

export function dictionaryKeys(locale: Locale): string[] {
  return Object.keys(dictionaries[locale]);
}

export function hasKey(locale: Locale, key: string): boolean {
  return Object.prototype.hasOwnProperty.call(dictionaries[locale], key);
}

export type TranslateParams = Record<string, string | number | null | undefined>;

/**
 * Translate a key for a locale, interpolating {placeholders}. Numbers are formatted
 * with the locale's own digits, so an Arabic page never shows a Latin "400".
 * Falls back to English and finally to the key itself (the i18n test asserts no key
 * ever reaches a rendered page).
 */
export function translate(locale: Locale, key: string, params: TranslateParams = {}): string {
  const template = dictionaries[locale][key] ?? dictionaries[DEFAULT_LOCALE][key];
  if (template === undefined) return key;

  return template.replace(/\{(\w+)\}/g, (match, name: string) => {
    const value = params[name];
    if (value === undefined || value === null) return match;
    if (typeof value === 'number') {
      return new Intl.NumberFormat(localeTag(locale)).format(value);
    }
    return String(value);
  });
}

export type Translator = (key: string, params?: TranslateParams) => string;

export function translator(locale: Locale): Translator {
  return (key, params) => translate(locale, key, params);
}

/** Keys present in one dictionary but not the other (used by the i18n test). */
export function dictionaryDiff(): { missingInAr: string[]; missingInEn: string[] } {
  const enKeys = new Set(dictionaryKeys('en'));
  const arKeys = new Set(dictionaryKeys('ar'));
  return {
    missingInAr: [...enKeys].filter((key) => !arKeys.has(key)).sort(),
    missingInEn: [...arKeys].filter((key) => !enKeys.has(key)).sort(),
  };
}

/** Keys whose value is empty or whitespace only. */
export function emptyKeys(): Record<Locale, string[]> {
  const empty = (locale: Locale) =>
    Object.entries(dictionaries[locale])
      .filter(([, value]) => !value || value.trim() === '')
      .map(([key]) => key)
      .sort();
  return { en: empty('en'), ar: empty('ar') };
}
