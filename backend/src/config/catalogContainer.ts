import type {CatalogRepository} from '../modules/catalog/application/ports/CatalogRepository.js';
import {MemoryCatalogRepository} from '../modules/catalog/infrastructure/persistence/MemoryCatalogRepository.js';
import {PrismaCatalogRepository} from '../modules/catalog/infrastructure/persistence/PrismaCatalogRepository.js';
let instance:CatalogRepository|undefined;
export function catalogRepository():CatalogRepository {
 if(instance)return instance;
 const mode=process.env.PERSISTENCE??'prisma';
 if(mode==='memory') return (instance=new MemoryCatalogRepository());
 if(mode==='prisma'){
  const url=process.env.DATABASE_URL;
  if(!url)throw new Error('DATABASE_URL no está configurada.');
  return (instance=new PrismaCatalogRepository(url));
 }
 throw new Error(`PERSISTENCE inválido: ${mode}`);
}
