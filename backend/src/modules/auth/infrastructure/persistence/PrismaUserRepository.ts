import { PrismaClient } from '../../../../generated/prisma/client.js';
import { PrismaPg } from '@prisma/adapter-pg';
import { normalizeUsername, type UserCredentials } from '../../domain/User.js';
import type { UserRepository } from '../../application/ports/UserRepository.js';

/** Adaptador PostgreSQL: lee public.users y su rol (public.roles) del esquema V5. */
export class PrismaUserRepository implements UserRepository {
  private readonly db: PrismaClient;

  constructor(url: string) {
    this.db = new PrismaClient({ adapter: new PrismaPg({ connectionString: url }) });
  }

  async findByUsername(username: string): Promise<UserCredentials | null> {
    const row = await this.db.users.findUnique({
      where: { username: normalizeUsername(username) },
      include: { roles: { select: { name: true } } },
    });
    if (!row) {
      return null;
    }
    return {
      id: row.id.toString(),
      username: row.username,
      fullName: `${row.name} ${row.last_name}`.trim(),
      role: row.roles.name,
      status: row.status,
      passwordHash: row.password_hash,
    };
  }
}
