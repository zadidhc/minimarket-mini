/**
 * Crea el primer usuario administrador en PostgreSQL (esquema V5) sin borrar datos.
 *
 * Uso (con los contenedores levantados):
 *   docker compose exec backend npx tsx src/scripts-create-admin.ts <usuario> <contraseña> [nombre] [apellido]
 * También acepta ADMIN_USERNAME y ADMIN_PASSWORD como variables de entorno.
 *
 * Si todavía no existen, crea además un negocio y una sucursal de demostración (datos ficticios)
 * y el rol ADMINISTRADOR, porque users.branch_id y users.role_id son obligatorios en V5.
 */
import { PrismaClient } from './generated/prisma/client.js';
import { PrismaPg } from '@prisma/adapter-pg';
import { MIN_PASSWORD_LENGTH, normalizeUsername, USERNAME_PATTERN } from './modules/auth/domain/User.js';
import { ScryptPasswordHasher } from './modules/auth/infrastructure/security/ScryptPasswordHasher.js';

const ROLE_NAME = 'ADMINISTRADOR';
const DEMO_RUC = '20000000001';

const [argUser, argPassword, argName, argLastName] = process.argv.slice(2);
const username = normalizeUsername(argUser ?? process.env.ADMIN_USERNAME);
const password = argPassword ?? process.env.ADMIN_PASSWORD ?? '';
const name = (argName ?? 'Administrador').trim().slice(0, 60);
const lastName = (argLastName ?? 'del sistema').trim().slice(0, 100);

if (!USERNAME_PATTERN.test(username)) {
  console.error('Usuario no válido: usa de 3 a 30 caracteres (minúsculas, números, punto, guion o guion bajo).');
  console.error('Uso: npx tsx src/scripts-create-admin.ts <usuario> <contraseña> [nombre] [apellido]');
  process.exit(1);
}
if (password.length < MIN_PASSWORD_LENGTH) {
  console.error(`La contraseña debe tener al menos ${MIN_PASSWORD_LENGTH} caracteres.`);
  process.exit(1);
}

const url = process.env.DATABASE_URL;
if (!url) {
  console.error('DATABASE_URL no está configurada.');
  process.exit(1);
}

const db = new PrismaClient({ adapter: new PrismaPg({ connectionString: url }) });
try {
  if (await db.users.findUnique({ where: { username } })) {
    console.error(`El usuario "${username}" ya existe. No se modificó nada.`);
    process.exitCode = 1;
  } else {
    const passwordHash = await new ScryptPasswordHasher().hash(password);
    const created = await db.$transaction(async (tx) => {
      const business =
        (await tx.businesses.findFirst({ orderBy: { id: 'asc' } })) ??
        (await tx.businesses.create({
          data: {
            trade_name: 'Minimarket Demo',
            legal_name: 'Minimarket Demo S.A.C.',
            ruc: DEMO_RUC,
            tax_regime: 'RMT',
          },
        }));
      const branch =
        (await tx.branches.findFirst({ where: { business_id: business.id }, orderBy: { id: 'asc' } })) ??
        (await tx.branches.create({
          data: { business_id: business.id, code: 'PRINCIPAL', name: 'Tienda principal', address: 'Dirección de demostración' },
        }));
      const role = await tx.roles.upsert({
        where: { name: ROLE_NAME },
        update: {},
        create: { name: ROLE_NAME, description: 'Administra el catálogo de productos' },
      });
      return tx.users.create({
        data: {
          username,
          name,
          last_name: lastName,
          password_hash: passwordHash,
          branch_id: branch.id,
          role_id: role.id,
        },
      });
    });
    console.log(`Usuario "${created.username}" creado con el rol ${ROLE_NAME}. Ya puede iniciar sesión.`);
  }
} finally {
  await db.$disconnect();
}
