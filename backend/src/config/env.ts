const parsePort = (rawPort: string | undefined, fallback: number): number => {
  if (!rawPort) {
    return fallback;
  }

  const parsed = Number(rawPort);
  if (!Number.isInteger(parsed) || parsed < 1 || parsed > 65535) {
    throw new Error(`Puerto inválido en PORT: "${rawPort}"`);
  }

  return parsed;
};

export const env = {
  nodeEnv: process.env.NODE_ENV ?? 'development',
  port: parsePort(process.env.PORT, 3000),
  serviceName: process.env.SERVICE_NAME ?? 'minimarket-backend',
} as const;
