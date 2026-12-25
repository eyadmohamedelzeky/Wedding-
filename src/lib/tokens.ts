import jwt from 'jsonwebtoken';
import { config } from '../config';
import { UnauthorizedError } from './errors';

export type TokenPayload = {
  sub: string; // user id
  admin: boolean; // platform admin flag
};

export function signToken(payload: TokenPayload): string {
  return jwt.sign(payload, config.jwtSecret, { expiresIn: config.tokenTtlSeconds });
}

export function verifyToken(token: string): TokenPayload {
  try {
    const decoded = jwt.verify(token, config.jwtSecret) as Partial<TokenPayload>;
    if (!decoded?.sub) throw new Error('missing subject');
    return { sub: String(decoded.sub), admin: Boolean(decoded.admin) };
  } catch {
    throw new UnauthorizedError('Invalid or expired session');
  }
}
