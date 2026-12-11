import { randomBytes, scrypt, timingSafeEqual, type ScryptOptions } from 'node:crypto';
import type { PasswordHasher } from '../../application/ports/PasswordHasher.js';

const KEY_LENGTH = 64;
const SALT_BYTES = 16;
const DEFAULTS = { N: 16384, r: 8, p: 1 } as const;

function derive(password: string, salt: Buffer, options: ScryptOptions): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    scrypt(password, salt, KEY_LENGTH, options, (error, key) => (error ? reject(error) : resolve(key)));
  });
}

/**
 * Hash con scrypt (módulo node:crypto, sin dependencias externas).
 * Formato almacenado en users.password_hash: scrypt$N$r$p$<sal base64>$<hash base64>
 */
export class ScryptPasswordHasher implements PasswordHasher {
  async hash(plainPassword: string): Promise<string> {
    const salt = randomBytes(SALT_BYTES);
    const key = await derive(plainPassword, salt, DEFAULTS);
    return ['scrypt', DEFAULTS.N, DEFAULTS.r, DEFAULTS.p, salt.toString('base64'), key.toString('base64')].join('$');
  }

  async verify(plainPassword: string, storedHash: string): Promise<boolean> {
    const parts = storedHash.split('$');
    if (parts.length !== 6 || parts[0] !== 'scrypt') {
      return false;
    }
    const [, n, r, p, saltB64 = '', keyB64 = ''] = parts;
    const options = { N: Number(n), r: Number(r), p: Number(p) };
    if (![options.N, options.r, options.p].every((value) => Number.isInteger(value) && value > 0)) {
      return false;
    }
    const expected = Buffer.from(keyB64, 'base64');
    if (expected.length !== KEY_LENGTH) {
      return false;
    }
    const actual = await derive(plainPassword, Buffer.from(saltB64, 'base64'), options);
    return timingSafeEqual(actual, expected);
  }
}
