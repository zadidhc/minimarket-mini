import { AuthService } from '../../src/modules/auth/application/use-cases/AuthService.js';
import { MemoryUserRepository } from '../../src/modules/auth/infrastructure/persistence/MemoryUserRepository.js';
import { HmacTokenService } from '../../src/modules/auth/infrastructure/security/HmacTokenService.js';
import { ScryptPasswordHasher } from '../../src/modules/auth/infrastructure/security/ScryptPasswordHasher.js';

export const TEST_SECRET = 'secreto-de-pruebas-con-al-menos-32-caracteres';
export const TEST_USER = { username: 'cajero', password: 'clave-segura-123' };

/** AuthService en memoria con un usuario activo (cajero) y uno inactivo (antiguo). */
export async function createTestAuth(now: () => number = Date.now) {
  const hasher = new ScryptPasswordHasher();
  const users = new MemoryUserRepository([
    {
      id: '1',
      username: TEST_USER.username,
      fullName: 'Caja Principal',
      role: 'ADMINISTRADOR',
      status: 'ACTIVO',
      passwordHash: await hasher.hash(TEST_USER.password),
    },
    {
      id: '2',
      username: 'antiguo',
      fullName: 'Usuario Inactivo',
      role: 'ADMINISTRADOR',
      status: 'INACTIVO',
      passwordHash: await hasher.hash(TEST_USER.password),
    },
  ]);
  return new AuthService(users, hasher, new HmacTokenService(TEST_SECRET, 3600, now));
}
