import type { NextFunction, Request, Response } from 'express';
import { config } from '../config';
import { findUserById } from '../db/platform';
import { asyncHandler } from '../lib/async';
import { ForbiddenError, UnauthorizedError } from '../lib/errors';
import { verifyToken } from '../lib/tokens';

export function extractToken(req: Request): string | null {
  const header = req.headers.authorization;
  if (header && header.startsWith('Bearer ')) return header.slice('Bearer '.length).trim();
  const cookies = (req as Request & { cookies?: Record<string, string> }).cookies;
  const cookie = cookies?.[config.cookieName];
  return cookie ?? null;
}

/**
 * Populates req.auth when a valid session is present. Never rejects: public pages
 * stay public, and invalid/expired tokens are simply treated as anonymous.
 */
export const authenticate = asyncHandler(async (req: Request, _res: Response, next: NextFunction) => {
  const token = extractToken(req);
  if (!token) return next();
  let userId: string;
  try {
    userId = verifyToken(token).sub;
  } catch {
    return next();
  }
  const user = await findUserById(userId);
  if (!user) return next();
  req.auth = {
    userId: user.id,
    email: user.email,
    name: user.name,
    isPlatformAdmin: user.isPlatformAdmin,
  };
  next();
});

export function requireAuth(req: Request, _res: Response, next: NextFunction): void {
  if (!req.auth) return next(new UnauthorizedError());
  next();
}

export function requirePlatformAdmin(req: Request, _res: Response, next: NextFunction): void {
  if (!req.auth) return next(new UnauthorizedError());
  if (!req.auth.isPlatformAdmin) {
    return next(new ForbiddenError('Platform admin access required', 'PLATFORM_ADMIN_ONLY'));
  }
  next();
}
