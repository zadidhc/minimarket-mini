import {PrismaClient} from './generated/prisma/client.js';
import {PrismaPg} from '@prisma/adapter-pg';
const url=process.env.DATABASE_URL;
if(!url)throw new Error('DATABASE_URL no configurada');
const db=new PrismaClient({adapter:new PrismaPg({connectionString:url})});
try {const categories=await db.categories.count();const products=await db.products.count();console.log(JSON.stringify({categories,products,source:'Prisma ORM 7'}));if(categories!==5||products!==10)console.log('AVISO: los conteos cambiaron respecto al seed inicial.');}
finally {await db.$disconnect()}
