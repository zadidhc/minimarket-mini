import express, { type Express } from 'express';
import { authService } from './config/authContainer.js';
import { catalogRepository } from './config/catalogContainer.js';
import type { AuthService } from './modules/auth/application/use-cases/AuthService.js';
import { authErrorHandler, createAuthRouter, requireAuth } from './modules/auth/infrastructure/http/authRoutes.js';
import type { CatalogRepository } from './modules/catalog/application/ports/CatalogRepository.js';
import { catalogErrorHandler, createCatalogRouter } from './modules/catalog/infrastructure/http/catalogRoutes.js';
import { errorHandler, notFoundHandler } from './shared/http/error-handler.js';

export function createApp(repo?: CatalogRepository, auth?: AuthService): Express {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok', service: 'minimarket-backend' });
  });

  const authSvc = auth ?? authService();
  // /api/auth/login es público; el resto de /api exige un token válido.
  app.use('/api/auth', createAuthRouter(authSvc));
  app.use('/api', requireAuth(authSvc), createCatalogRouter(repo ?? catalogRepository()));
  app.use(authErrorHandler);
  app.use(catalogErrorHandler);
  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}

export default createApp;
