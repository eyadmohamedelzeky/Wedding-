import { localeTag, type Locale } from './index';

const AR_DIGITS = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

export type Formatters = {
  num: (value: number) => string;
  money: (cents: number) => string;
  date: (value: Date | string) => string;
  digits: (value: string | number) => string;
  phone: (value: string | null | undefined) => string;
  percent: (rate: number) => string;
};

/**
 * Locale-aware formatters. Numbers, dates, currency and phone digits follow the
 * active language: Arabic pages use Arabic-Indic digits (٤٥٠٬٠٠٠) and the Egyptian
 * pound symbol, English pages use Latin digits.
 */
export function createFormatters(locale: Locale, currency = 'EGP'): Formatters {
  const tag = localeTag(locale);
  const number = new Intl.NumberFormat(tag);
  const money = new Intl.NumberFormat(tag, {
    style: 'currency',
    currency,
    maximumFractionDigits: 0,
  });
  const date = new Intl.DateTimeFormat(tag, { day: 'numeric', month: 'short', year: 'numeric' });
  const percent = new Intl.NumberFormat(tag, { style: 'percent', maximumFractionDigits: 0 });

  const digits = (value: string | number): string => {
    const text = String(value ?? '');
    if (locale !== 'ar') return text;
    return text.replace(/[0-9]/g, (d) => AR_DIGITS[Number(d)]);
  };

  return {
    num: (value) => number.format(value ?? 0),
    money: (cents) => money.format((cents ?? 0) / 100),
    date: (value) => date.format(new Date(value)),
    digits,
    phone: (value) => (value ? digits(value) : '—'),
    percent: (rate) => percent.format(rate ?? 0),
  };
}
