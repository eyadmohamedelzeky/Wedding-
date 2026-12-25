import path from 'node:path';
import cookieParser from 'cookie-parser';
import express from 'express';
import swaggerUi from 'swagger-ui-express';
import './http/types';
import { config } from './config';
import { authenticate } from './middleware/auth';
import { localeMiddleware } from './middleware/locale';
import { errorHandler, notFoundHandler } from './middleware/error';
import { openApiDocument } from './openapi';
import { adminRouter } from './routes/admin';
import { authRouter } from './routes/auth';
import { meRouter } from './routes/me';
import { publicRouter } from './routes/public';
import { tenantRouter } from './routes/tenant';
import { webRouter } from './web/routes';

/**
 * A browser client (the Flutter web build) runs on another origin, so the API
 * has to say who may call it. CORS_ORIGIN defaults to * for local development;
 * set it to a single origin in production.
 */
function cors(origin: string) {
  return (req: express.Request, res: express.Response, next: express.NextFunction) => {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
    res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, DELETE, OPTIONS');
    if (req.method === 'OPTIONS') {
      res.status(204).end();
      return;
    }
    next();
  };
}

export function createApp(): express.Express {
  const app = express();
  app.disable('x-powered-by');
  app.set('view engine', 'ejs');
  app.set('views', path.resolve(process.cwd(), 'views'));

  app.use(cors(config.corsOrigin));
  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: false }));
  app.use(cookieParser());
  app.use('/assets', express.static(path.resolve(process.cwd(), 'public'), { maxAge: '7d' }));
  app.use(localeMiddleware);
  app.use(authenticate);

  app.get('/health', (_req, res) => res.json({ status: 'ok', uptime: process.uptime() }));

  app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(openApiDocument));
  app.get('/api/openapi.json', (_req, res) => res.json(openApiDocument));

  app.use('/api/auth', authRouter);
  app.use('/api/public', publicRouter);
  app.use('/api/me', meRouter);
  app.use('/api/tenants', tenantRouter);
  app.use('/api/admin', adminRouter);
  app.use('/api', notFoundHandler);

  app.use('/', webRouter);

  app.use((req, res) => {
    res.status(404).render('error', {
      status: 404,
      titleKey: 'err.page404.title',
      textKey: 'err.page404.text',
      user: req.auth ?? null,
    });
  });

  app.use(errorHandler);
  return app;
}
