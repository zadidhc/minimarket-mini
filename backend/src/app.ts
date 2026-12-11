import express from 'express';
import { env } from './config/env.js';
import { errorHandler, notFoundHandler } from './shared/http/error-handler.js';

export function createApp() {
  const app = express();

  app.use(express.json());

  app.get('/health', (_req, res) => {
    res.status(200).json({
      status: 'ok',
      service: env.serviceName,
    });
  });

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}
