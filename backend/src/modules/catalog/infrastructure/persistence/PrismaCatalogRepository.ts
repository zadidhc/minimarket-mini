import {PrismaClient} from '../../../../generated/prisma/client.js';
import {PrismaPg} from '@prisma/adapter-pg';
import {DomainError,type Category,type ProductInput,type ProductOutput,type ProductStatus} from '../../domain/Product.js';
import type {CatalogRepository,ProductFilters} from '../../application/ports/CatalogRepository.js';
const prefixes:Record<string,string>={'Bebidas':'BEB','Lácteos':'LAC','Abarrotes':'ABA','Snacks y Dulces':'SNK','Limpieza y Hogar':'LIM'};
const stringify=(v:unknown)=>v==null?null:String(v);
export class PrismaCatalogRepository implements CatalogRepository {
 private db:PrismaClient;
 constructor(url:string){this.db=new PrismaClient({adapter:new PrismaPg({connectionString:url})})}
 private async output(row:any):Promise<ProductOutput>{const category=await this.db.categories.findUnique({where:{id:row.category_id}});return {id:String(row.id),code:row.code,categoryId:String(row.category_id),categoryName:category?.name??'Sin categoría',name:row.name,description:row.description,barcode:row.barcode,unitOfMeasure:row.unit_of_measure,salePrice:Number(row.sale_price),promotionalPrice:row.promotional_price==null?null:Number(row.promotional_price),promotionStartAt:row.promotion_start_at?.toISOString()??null,promotionEndAt:row.promotion_end_at?.toISOString()??null,imageUrl:row.image_url,tracksExpiration:row.tracks_expiration,defaultVatAffectation:row.default_vat_affectation,status:row.status} as ProductOutput}
 async categories():Promise<Category[]>{return (await this.db.categories.findMany({orderBy:{name:'asc'}})).map(c=>({id:String(c.id),name:c.name}))}
 async list(f:ProductFilters){const where:any={};if(f.status&&f.status!=='TODOS')where.status=f.status;if(f.categoryId)where.category_id=BigInt(f.categoryId);if(f.q)where.OR=[{name:{contains:f.q,mode:'insensitive'}},{code:{contains:f.q,mode:'insensitive'}},{barcode:{contains:f.q,mode:'insensitive'}}];const [rows,total]=await Promise.all([this.db.products.findMany({where,skip:(f.page-1)*f.pageSize,take:f.pageSize,orderBy:{id:'asc'}}),this.db.products.count({where})]);return {items:await Promise.all(rows.map(r=>this.output(r))),total}}
 async get(id:string){const r=await this.db.products.findUnique({where:{id:BigInt(id)}});return r?this.output(r):null}
 private values(i:ProductInput){return {category_id:BigInt(i.categoryId),barcode:i.barcode||null,name:i.name,description:i.description||null,unit_of_measure:i.unitOfMeasure,sale_price:String(i.salePrice),promotional_price:i.promotionalPrice==null?null:String(i.promotionalPrice),promotion_start_at:i.promotionStartAt?new Date(i.promotionStartAt):null,promotion_end_at:i.promotionEndAt?new Date(i.promotionEndAt):null,image_url:i.imageUrl||null,tracks_expiration:i.tracksExpiration,default_vat_affectation:i.defaultVatAffectation}}
 private translate(error:any):never{if(error?.code==='P2002')throw new DomainError('Ya existe un producto con ese código o código de barras.',409);if(error?.code==='P2025')throw new DomainError('Producto no encontrado.',404);throw error}
 async create(input:ProductInput){try{const row=await this.db.$transaction(async tx=>{const cat=await tx.categories.findUnique({where:{id:BigInt(input.categoryId)}});if(!cat)throw new DomainError('Categoría no encontrada.',404);const prefix=prefixes[cat.name]??'PRO';// Bloqueo de transacción por prefijo, para evitar dos correlativos iguales.
 await tx.$queryRaw`SELECT pg_advisory_xact_lock(hashtext(${`catalog-${prefix}`}))::text AS locked`;
 const previous=await tx.products.findMany({where:{code:{startsWith:`${prefix}-`}},select:{code:true}});
 const max=Math.max(0,...previous.map(p=>Number(p.code.slice(prefix.length+1))||0));const code=`${prefix}-${String(max+1).padStart(3,'0')}`;
 return tx.products.create({data:{...this.values(input),code,status:'ACTIVO'}});
 });return this.output(row)}catch(e){return this.translate(e)}}
 async update(id:string,input:ProductInput){try{const old=await this.db.products.findUnique({where:{id:BigInt(id)}});if(!old)throw new DomainError('Producto no encontrado.',404);if(old.tracks_expiration!==input.tracksExpiration){const found=await this.db.$queryRaw<Array<{blocked:boolean}>>`SELECT EXISTS(SELECT 1 FROM public.inventories i WHERE i.product_id=${BigInt(id)} AND (i.quantity_on_hand > 0 OR EXISTS(SELECT 1 FROM public.inventory_movements m WHERE m.inventory_id=i.id))) AS blocked`;if(found[0]?.blocked)throw new DomainError('No se puede cambiar el control de vencimiento cuando existe stock o movimientos.');}
 const row=await this.db.products.update({where:{id:BigInt(id)},data:this.values(input)});return this.output(row)}catch(e){return this.translate(e)}}
 async setStatus(id:string,status:ProductStatus){try{return this.output(await this.db.products.update({where:{id:BigInt(id)},data:{status}}))}catch(e){return this.translate(e)}}
}
