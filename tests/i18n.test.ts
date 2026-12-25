import { readdirSync, readFileSync, statSync } from 'node:fs';
import path from 'node:path';
import request from 'supertest';
import { beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import {
  dictionaries,
  dictionaryDiff,
  dictionaryKeys,
  emptyKeys,
  hasKey,
  LOCALES,
  translate,
} from '../src/i18n';
import { buildWorld, resetDatabase, type World } from './fixtures';

const app = createApp();
const cookie = (token: string) => `whs_token=${token}`;
const escape = (value: string) => value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
const keyPattern = new RegExp(`\\b(${dictionaryKeys('en').map(escape).join('|')})\\b`);

let w: World;

beforeAll(async () => {
  await resetDatabase();
  w = await buildWorld();
});

/* ------------------------------------------------------------------ helpers */

function viewFiles(dir: string): string[] {
  return readdirSync(dir).flatMap((entry) => {
    const full = path.join(dir, entry);
    return statSync(full).isDirectory() ? viewFiles(full) : full.endsWith('.ejs') ? [full] : [];
  });
}

function keysUsedInTemplates(): { file: string; key: string }[] {
  const root = path.resolve(__dirname, '..', 'views');
  const used: { file: string; key: string }[] = [];
  for (const file of viewFiles(root)) {
    const source = readFileSync(file, 'utf8');
    for (const match of source.matchAll(/\bt\(\s*'([^']+)'/g)) {
      used.push({ file: path.relative(root, file), key: match[1] });
    }
  }
  return used;
}

type PageCheck = { url: string; token?: string };

function pagesToCheck(): PageCheck[] {
  const a = w.tenants.a.id;
  return [
    { url: '/' },
    { url: '/plans' },
    { url: `/halls/${w.halls.aHall1.id}` },
    { url: '/login' },
    { url: '/register' },
    { url: '/onboarding' },
    { url: `/invite/${w.invite.token}` },
    { url: '/account', token: w.tokens.customer },
    { url: '/dashboard', token: w.tokens.manager },
    { url: `/dashboard?tenant=${a}`, token: w.tokens.ownerA },
    { url: `/dashboard/halls?tenant=${a}`, token: w.tokens.ownerA },
    { url: `/dashboard/bookings?tenant=${a}`, token: w.tokens.ownerA },
    { url: `/dashboard/customers?tenant=${a}`, token: w.tokens.ownerA },
    { url: `/dashboard/employees?tenant=${a}`, token: w.tokens.ownerA },
    { url: `/dashboard/settings?tenant=${a}`, token: w.tokens.ownerA },
    { url: `/dashboard/analytics?tenant=${a}`, token: w.tokens.ownerA },
    { url: '/admin', token: w.tokens.admin },
    { url: '/admin/halls', token: w.tokens.admin },
    { url: '/admin/bookings', token: w.tokens.admin },
    { url: '/admin/plans', token: w.tokens.admin },
    { url: `/admin/tenants/${a}`, token: w.tokens.admin },
    { url: `/pending?tenant=${w.tenants.pending.id}`, token: w.tokens.ownerPending },
  ];
}

/* ---------------------------------------------------------------- the checks */

describe('dictionaries', () => {
  it('have the same keys in both languages', () => {
    const diff = dictionaryDiff();
    expect(diff.missingInAr).toEqual([]);
    expect(diff.missingInEn).toEqual([]);
  });

  it('have no empty values', () => {
    const empty = emptyKeys();
    expect(empty.en).toEqual([]);
    expect(empty.ar).toEqual([]);
  });

  it('use namespaced keys and matching placeholders', () => {
    for (const locale of LOCALES) {
      for (const [key, value] of Object.entries(dictionaries[locale])) {
        expect(key, `key "${key}" should be namespaced`).toMatch(/^[a-z][a-zA-Z0-9]*\.[a-zA-Z0-9_.]+$/);
        expect(value.trim(), `key "${key}" (${locale}) is blank`).not.toBe('');
      }
    }

    const placeholders = (value: string) => (value.match(/\{(\w+)\}/g) ?? []).sort();
    for (const key of dictionaryKeys('en')) {
      expect(placeholders(dictionaries.ar[key]), `placeholders differ for "${key}"`).toEqual(
        placeholders(dictionaries.en[key]),
      );
    }
  });

  it('cover every key used in a template', () => {
    const missing: string[] = [];
    for (const { file, key } of keysUsedInTemplates()) {
      // `t('status.' + x)` is a dynamic namespace: require real keys behind it.
      if (key.endsWith('.')) {
        for (const locale of LOCALES) {
          if (!dictionaryKeys(locale).some((candidate) => candidate.startsWith(key))) {
            missing.push(`${file}: no dictionary keys behind prefix "${key}" (${locale})`);
          }
        }
        continue;
      }
      for (const locale of LOCALES) {
        if (!hasKey(locale, key)) missing.push(`${file}: ${key} (${locale})`);
      }
    }
    expect(missing).toEqual([]);
  });

  it('cover every enum value the views build keys from', () => {
    const enums: Record<string, string[]> = {
      status: [
        'pending', 'approved', 'suspended', 'rejected', 'trialing', 'active', 'past_due',
        'expired', 'canceled', 'confirmed', 'cancelled', 'completed', 'draft', 'published', 'hidden', 'none',
      ],
      role: ['tenant_owner', 'tenant_manager', 'tenant_staff'],
      unit: ['per_event', 'per_guest', 'per_hour'],
      source: ['public', 'dashboard'],
      period: ['monthly', 'annual'],
      feature: [
        'public_listing', 'online_booking', 'offers', 'analytics', 'custom_branding',
        'multi_hall', 'staff_accounts', 'api_access', 'priority_support',
      ],
    };
    const missing: string[] = [];
    for (const [namespace, values] of Object.entries(enums)) {
      for (const value of values) {
        for (const locale of LOCALES) {
          if (!hasKey(locale, `${namespace}.${value}`)) missing.push(`${namespace}.${value} (${locale})`);
        }
      }
    }
    expect(missing).toEqual([]);
  });

  it('formats numbers with the locale digits', () => {
    expect(translate('en', 'home.results.title', { count: 4 })).toBe('4 halls available');
    expect(translate('ar', 'home.results.title', { count: 4 })).toBe('٤ قاعة متاحة');
    expect(translate('ar', 'common.guestsUpTo', { count: 1250 })).toContain('١٬٢٥٠');
  });
});

describe('every page renders in both languages', () => {
  it('serves each page with the right lang, dir and no raw keys', async () => {
    const problems: string[] = [];

    for (const { url, token } of pagesToCheck()) {
      for (const locale of LOCALES) {
        const sep = url.includes('?') ? '&' : '?';
        const target = `${url}${sep}lang=${locale}`;
        const res = token
          ? await request(app).get(target).set('Cookie', cookie(token))
          : await request(app).get(target);

        if (res.status !== 200) {
          problems.push(`${target} -> HTTP ${res.status}`);
          continue;
        }
        const html = res.text;
        const dir = locale === 'ar' ? 'rtl' : 'ltr';

        if (!html.includes(`lang="${locale}"`)) problems.push(`${target} missing lang="${locale}"`);
        if (!html.includes(`dir="${dir}"`)) problems.push(`${target} missing dir="${dir}"`);
        if (!html.includes(`class="${dir}`)) problems.push(`${target} missing body class "${dir}"`);
        if (html.includes('<%')) problems.push(`${target} leaked an EJS tag`);
        if (html.includes('undefined')) problems.push(`${target} rendered "undefined"`);
        if (html.includes('[object Object]')) problems.push(`${target} rendered an object`);
        if (keyPattern.test(html)) {
          problems.push(`${target} leaked a translation key: ${(html.match(keyPattern) ?? [])[0]}`);
        }
      }
    }

    expect(problems).toEqual([]);
  }, 60000);

  it('shows Arabic content and Arabic digits on the Arabic pages', async () => {
    const ar = await request(app).get('/?lang=ar');
    expect(ar.status).toBe(200);
    expect(ar.text).toContain('قاعة ألفا الرئيسية');
    expect(ar.text).toContain('قاعات ألفا');
    expect(ar.text).toContain('القاهرة');
    expect(ar.text).not.toContain('Alpha Main Hall');
    expect(/[٠-٩]/.test(ar.text)).toBe(true);

    const en = await request(app).get('/?lang=en');
    expect(en.text).toContain('Alpha Main Hall');
    expect(en.text).toContain('Alpha Halls');
    expect(en.text).not.toContain('قاعة ألفا الرئيسية');
    expect(/[٠-٩]/.test(en.text)).toBe(false);
  });

  it('uses Arabic-Indic digits everywhere Arabic text shows a number', async () => {
    const problems: string[] = [];

    for (const { url, token } of pagesToCheck()) {
      const sep = url.includes('?') ? '&' : '?';
      const target = `${url}${sep}lang=ar`;
      const res = token
        ? await request(app).get(target).set('Cookie', cookie(token))
        : await request(app).get(target);
      if (res.status !== 200) continue;

      const text = res.text
        .replace(/<script[\s\S]*?<\/script>/g, ' ')
        .replace(/<style[\s\S]*?<\/style>/g, ' ')
        .replace(/<[^>]+>/g, ' ');
      const tokens = text.match(/[^\s<>]{0,12}[0-9][^\s<>]{0,12}/g) ?? [];
      // Technical strings (ids, slugs, urls, codes) may keep Latin digits; plain numbers may not.
      const latin = tokens.filter((token) => !/[A-Za-z_/#@:%]/.test(token));
      if (latin.length) problems.push(`${target} shows Latin digits: ${latin.slice(0, 4).join(', ')}`);
    }

    expect(problems).toEqual([]);
  }, 60000);

  it('keeps Arabic navigation, footer and feature copy free of Latin words', () => {
    const ar = dictionaries.ar as Record<string, string>;
    const keys = [
      'footer.note',
      'footer.apiDocs',
      'footer.openapi',
      'footer.health',
      'feature.api_access',
      'admin.tenants.feeRange',
    ];
    for (const key of keys) {
      expect(ar[key], key).toBeDefined();
      expect(ar[key], key).not.toMatch(/[A-Za-z]/);
    }
  });

  it('mirrors the layout class for RTL and not for LTR', async () => {
    const ar = await request(app).get('/plans?lang=ar');
    const en = await request(app).get('/plans?lang=en');
    expect(ar.text).toMatch(/<body class="rtl/);
    expect(en.text).toMatch(/<body class="ltr/);
    expect(ar.text).toContain('dir="rtl"');
    expect(en.text).toContain('dir="ltr"');
  });
});

describe('language choice persists', () => {
  it('writes a cookie and redirects back to the same page', async () => {
    const res = await request(app).get('/lang/ar?next=%2Fplans');
    expect(res.status).toBe(302);
    expect(res.headers.location).toBe('/plans');
    expect(String(res.headers['set-cookie'])).toContain('whs_lang=ar');
  });

  it('uses the saved cookie on later requests', async () => {
    const res = await request(app).get('/').set('Cookie', 'whs_lang=ar');
    expect(res.status).toBe(200);
    expect(res.text).toContain('dir="rtl"');
    expect(res.text).toContain('قاعة ألفا الرئيسية');
  });

  it('switches back to English with the other cookie value', async () => {
    const res = await request(app).get('/').set('Cookie', 'whs_lang=en');
    expect(res.text).toContain('dir="ltr"');
    expect(res.text).toContain('Alpha Main Hall');
  });

  it('offers a visible switcher on every page that points at both languages', async () => {
    const publicPages = ['/', '/plans', '/login', '/register', '/onboarding'];
    const privatePages: [string, string][] = [
      ['/dashboard', w.tokens.manager],
      [`/dashboard?tenant=${w.tenants.a.id}`, w.tokens.ownerA],
      ['/admin', w.tokens.admin],
      ['/account', w.tokens.customer],
    ];

    for (const url of publicPages) {
      const res = await request(app).get(url);
      expect(res.status, url).toBe(200);
      expect(res.text, url).toContain('class="lang-switch"');
      expect(res.text, url).toContain('/lang/en?next=');
      expect(res.text, url).toContain('/lang/ar?next=');
    }

    for (const [url, token] of privatePages) {
      const res = await request(app).get(url).set('Cookie', cookie(token));
      expect(res.status, url).toBe(200);
      expect(res.text, url).toContain('class="lang-switch"');
      expect(res.text, url).toContain('/lang/en?next=');
      expect(res.text, url).toContain('/lang/ar?next=');
    }
  });

  it('ignores an unsupported locale and falls back to English', async () => {
    const res = await request(app).get('/?lang=fr');
    expect(res.status).toBe(200);
    expect(res.text).toContain('dir="ltr"');
  });
});

describe('stylesheet and assets are served locally', () => {
  it('serves the design system from /assets with no external requests', async () => {
    const res = await request(app).get('/assets/css/app.css');
    expect(res.status).toBe(200);
    expect(res.headers['content-type']).toContain('text/css');
    expect(res.text).toContain('--brand-600');
    expect(res.text).toContain('inset-inline-start');
  });

  it('does not reference any external host in the HTML', async () => {
    for (const url of ['/', '/plans', '/login']) {
      const res = await request(app).get(url);
      expect(res.text, url).not.toMatch(/https?:\/\/(?!localhost)/);
    }
  });
});
