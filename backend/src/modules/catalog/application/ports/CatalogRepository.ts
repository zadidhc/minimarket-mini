import type { Category, ProductInput, ProductOutput, ProductStatus } from '../../domain/Product.js';
export type ProductFilters = { q?:string; categoryId?:string; status?:string; page:number; pageSize:number };
export interface CatalogRepository {
  list(filters:ProductFilters):Promise<{items:ProductOutput[];total:number}>;
  get(id:string):Promise<ProductOutput | null>;
  categories():Promise<Category[]>;
  create(input:ProductInput):Promise<ProductOutput>;
  update(id:string,input:ProductInput):Promise<ProductOutput>;
  setStatus(id:string,status:ProductStatus):Promise<ProductOutput>;
}
