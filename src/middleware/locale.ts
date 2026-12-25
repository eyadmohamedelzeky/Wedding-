import type { NextFunction, Request, Response } from 'express';
import { config } from '../config';
import { DEFAULT_LOCALE, dirFor, isLocale, LOCALES, translator, type Locale } from '../i18n';
import { createFormatters } from '../i18n/format';
import { createLocalizer } from '../i18n/localize';
import { badgeClass, brandColor, initials } from '../lib/badges';
import { icon } from '../web/icons';

export const LANG_COOKIE = 'whs_lang';

/** Accept-Language -> supported locale (only the first match matters). */
function fromHeader(header?: string): Locale | null {
  if (!header) return null;
  for (const part of header.split(',')) {
    const tag = part.trim().split(';')[0]?.toLowerCase() ?? '';
    if (tag.startsWith('ar')) return 'ar';
    if (tag.startsWith('en')) return 'en';
  }
  return null;
}

/**
 * Locale resolution order: explicit ?lang=, then the saved cookie, then the
 * browser header, then English. The switcher writes the cookie, so the choice
 * survives navigation and future visits.
 */
export function resolveLocale(req: Request): Locale {
  const query = typeof req.query.lang === 'string' ? req.query.lang : null;
  if (isLocale(query)) return query;

  const cookies = (req as Request & { cookies?: Record<string, string> }).cookies;
  const saved = cookies?.[LANG_COOKIE];
  if (isLocale(saved)) return saved;

  return fromHeader(req.headers['accept-language']) ?? DEFAULT_LOCALE;
}

/**
 * Installs everything a view needs: locale, direction, translator, formatters,
 * localiser for database content, icons and flash messages.
 */
export function localeMiddleware(req: Request, res: Response, next: NextFunction): void {
  const locale = resolveLocale(req);
  const t = translator(locale);
  const arg = typeof req.query.arg === 'string' ? req.query.arg : '';

  /** Flash values are dictionary keys; a leading "~" means "show as-is". */
  const resolveText = (raw: unknown): string | null => {
    if (typeof raw !== 'string' || raw === '') return null;
    if (raw.startsWith('~')) return raw.slice(1);
    return t(raw, { url: arg, id: arg });
  };

  res.locals.locale = locale;
  res.locals.path = req.path;
  res.locals.dir = dirFor(locale);
  res.locals.locales = LOCALES;
  res.locals.t = t;
  res.locals.fmt = createFormatters(locale, config.currency);
  res.locals.L = createLocalizer(locale, t);
  res.locals.otherLocale = locale === 'ar' ? 'en' : 'ar';
  res.locals.langPath = (target: string) => `/lang/${target}?next=${encodeURIComponent(req.originalUrl)}`;
  res.locals.badgeClass = badgeClass;
  res.locals.brandColor = brandColor;
  res.locals.initials = initials;
  res.locals.icon = icon;
  res.locals.currency = config.currency;
  res.locals.resolveText = resolveText;
  res.locals.ok = resolveText(req.query.ok);
  res.locals.err = resolveText(req.query.err);

  if (typeof res.locals.ok === 'string' && res.locals.ok) res.locals.ok = res.locals.ok;
  next();
}
