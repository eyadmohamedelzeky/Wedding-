import type { NextFunction, Request, Response } from 'express';
import { ZodError } from 'zod';
import { config } from '../config';
import { AppError, MissingTenantContextError } from '../lib/errors';

export function notFoundHandler(_req: Request, res: Response): void {
  res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Route not found' } });
}

function wantsHtml(req: Request): boolean {
  return !req.path.startsWith('/api') && Boolean(req.accepts('html'));
}

const STATUS_MESSAGE_KEY: Record<number, string> = {
  402: 'err.page402',
  403: 'err.page403',
  404: 'err.page404',
  422: 'err.page422',
  500: 'err.page500',
};

function renderError(req: Request, res: Response, status: number, message: string): void {
  if (wantsHtml(req)) {
    res.status(status).render('error', {
      status,
      titleKey: `${STATUS_MESSAGE_KEY[status] ?? 'err.page500'}.title`,
      textKey: `${STATUS_MESSAGE_KEY[status] ?? 'err.page500'}.text`,
      detail: message,
      user: req.auth ?? null,
    });
    return;
  }
  res.status(status).json({ error: { code: 'INTERNAL_ERROR', message: 'Internal server error' } });
}

export function errorHandler(err: unknown, req: Request, res: Response, _next: NextFunction): void {
  if (err instanceof ZodError) {
    const details = err.issues.map((issue) => ({ path: issue.path.join('.'), message: issue.message }));
    if (wantsHtml(req)) {
      res.status(422).render('error', {
        status: 422,
        titleKey: 'err.page422.title',
        textKey: 'err.page422.text',
        detail: details.map((d) => `${d.path}: ${d.message}`).join(', '),
        user: req.auth ?? null,
      });
      return;
    }
    res.status(422).json({ error: { code: 'VALIDATION_ERROR', message: 'Invalid request body', details } });
    return;
  }

  if (err instanceof AppError) {
    if (wantsHtml(req)) {
      res.status(err.status).render('error', {
        status: err.status,
        titleKey: `err.${err.code}`,
        detail: err.message,
        code: err.code,
        user: req.auth ?? null,
      });
      return;
    }
    res.status(err.status).json({ error: { code: err.code, message: err.message, details: err.details } });
    return;
  }

  if (err instanceof MissingTenantContextError) {
    // Programming error: never echo internals to the client.
    if (!config.isTest) console.error('[tenant-context]', err.message, req.method, req.originalUrl);
    renderError(req, res, 500, 'Internal server error');
    return;
  }

  if (!config.isTest) console.error('[error]', err);
  renderError(req, res, 500, 'Internal server error');
}
