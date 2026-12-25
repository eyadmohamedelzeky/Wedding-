/** Maps a status string to a badge variant class. Shared by every view. */
export function badgeClass(value?: string | null): string {
  switch (value) {
    case 'approved':
    case 'active':
    case 'confirmed':
    case 'completed':
    case 'published':
      return 'badge--ok';
    case 'pending':
    case 'trialing':
    case 'draft':
    case 'past_due':
      return 'badge--warn';
    case 'suspended':
    case 'rejected':
    case 'expired':
    case 'canceled':
    case 'cancelled':
      return 'badge--bad';
    default:
      return '';
  }
}

/** Deterministic accent colour for a tenant, used for hall marks and avatars. */
export function brandColor(tenant?: { branding?: unknown; name?: string | null } | null): string {
  let branding = tenant?.branding;
  if (typeof branding === 'string') {
    try {
      branding = JSON.parse(branding);
    } catch {
      branding = {};
    }
  }
  const primaryColor = (branding as { primaryColor?: unknown } | undefined)?.primaryColor;
  const candidate = typeof primaryColor === 'string' ? primaryColor : '';
  if (/^#[0-9a-fA-F]{6}$/.test(candidate)) return candidate;
  const name = String(tenant?.name ?? 'wedding');
  let hash = 0;
  for (let i = 0; i < name.length; i += 1) hash = (hash * 31 + name.charCodeAt(i)) % 360;
  return `hsl(${hash} 62% 42%)`;
}

/**
 * "Nile Grand Halls" -> "NG". Arabic names drop the definite article first so
 * "الحديقة الملكية" becomes "حم" instead of a meaningless "اا".
 */
export function initials(name?: string | null): string {
  const words = String(name ?? '')
    .trim()
    .split(/\s+/)
    .filter(Boolean)
    .map((word) => (word.length > 3 && word.startsWith('ال') ? word.slice(2) : word))
    .filter(Boolean);
  if (words.length === 0) return '·';
  const first = words[0]?.[0] ?? '';
  const second = words.length > 1 ? words[1]?.[0] ?? '' : '';
  return (first + second).toUpperCase();
}
