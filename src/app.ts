import path from 'node:path';
import cookieParser from 'cookie-parser';
import express from 'express';
import swaggerUi from 'swagger-ui-express';
import './http/types';
import { authenticate } from './middleware/auth';
import { errorHandler, notFoundHandler } from './middleware/error';
import { openApiDocument } from './openapi';
import { adminRouter } from './routes/admin';
import { authRouter } from './routes/auth';
import { publicRouter } from './routes/public';
import { tenantRouter } from './routes/tenant';
import { webRouter } from './web/routes';

export function createApp(): express.Express {
  const app = express();
  app.disable('x-powered-by');
  app.set('view engine', 'ejs');
  app.set('views', path.resolve(process.cwd(), 'views'));

  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: false }));
  app.use(cookieParser());
  app.use(authenticate);

  app.get('/health', (_req, res) => res.json({ status: 'ok', uptime: process.uptime() }));

  app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(openApiDocument));
  app.get('/api/openapi.json', (_req, res) => res.json(openApiDocument));

  app.use('/api/auth', authRouter);
  app.use('/api/public', publicRouter);
  app.use('/api/tenants', tenantRouter);
  app.use('/api/admin', adminRouter);
  app.use('/api', notFoundHandler);

  app.use('/', webRouter);

  app.use((req, res) => {
    res.status(404).render('error', {
      status: 404,
      message: 'Page not found',
      user: req.auth ?? null,
      ok: null,
      err: null,
    });
  });

  app.use(errorHandler);
  return app;
}
