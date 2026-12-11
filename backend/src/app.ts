import express, { type Express } from 'express';
import { catalogRepository } from './config/catalogContainer.js';
import type { CatalogRepository } from './modules/catalog/application/ports/CatalogRepository.js';
import { catalogErrorHandler, createCatalogRouter } from './modules/catalog/infrastructure/http/catalogRoutes.js';
import { errorHandler, notFoundHandler } from './shared/http/error-handler.js';

export function createApp(repo?: CatalogRepository): Express {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok', service: 'minimarket-backend' });
  });

  app.use('/api', createCatalogRouter(repo ?? catalogRepository()));
  app.use(catalogErrorHandler);
  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}

export default createApp;
