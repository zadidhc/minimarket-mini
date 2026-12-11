import {DomainError, validateProduct, type ProductInput, type ProductStatus} from '../../domain/Product.js';
import type {CatalogRepository,ProductFilters} from '../ports/CatalogRepository.js';
export class CatalogService {
 constructor(private readonly repo:CatalogRepository) {}
 list(filters:ProductFilters){return this.repo.list(filters)}
 categories(){return this.repo.categories()}
 async get(id:string){const p=await this.repo.get(id);if(!p)throw new DomainError('Producto no encontrado.',404);return p}
 create(input:ProductInput){return this.repo.create(validateProduct(input))}
 update(id:string,input:ProductInput){return this.repo.update(id,validateProduct(input))}
 setStatus(id:string,status:ProductStatus){if(!['ACTIVO','INACTIVO'].includes(status))throw new DomainError('Estado no válido.');return this.repo.setStatus(id,status)}
}
