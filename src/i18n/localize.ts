import { hasKey, type Locale, type Translator } from './index';

type Row = Record<string, any> | null | undefined;

/**
 * Localises database content. Seeded/demo rows carry `*Ar` columns; when a row has
 * no Arabic value we fall back to the English one rather than showing a blank.
 */
export function createLocalizer(locale: Locale, t: Translator) {
  const pick = (enValue?: string | null, arValue?: string | null): string => {
    if (locale === 'ar') return (arValue && arValue.trim()) || enValue || '';
    return (enValue && enValue.trim()) || arValue || '';
  };

  return {
    text: pick,
    name: (row: Row) => pick(row?.name, row?.nameAr),
    description: (row: Row) => pick(row?.description, row?.descriptionAr),
    city: (row: Row) => pick(row?.city, row?.cityAr),
    address: (row: Row) => pick(row?.address, row?.addressAr),
    title: (row: Row) => pick(row?.title, row?.titleAr),
    planName: (plan: Row) => pick(plan?.name, plan?.nameAr) || pick(plan?.code, plan?.code),
    /** Status / role / unit / feature keys are shared with the dictionary. */
    lookup: (namespace: string, value: string | null | undefined): string => {
      if (!value) return t('common.none');
      const key = `${namespace}.${value}`;
      return hasKey(locale, key) ? t(key) : value;
    },
  };
}

export type Localizer = ReturnType<typeof createLocalizer>;
