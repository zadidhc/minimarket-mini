import {DomainError,type Category,type ProductInput,type ProductOutput,type ProductStatus} from '../../domain/Product.js';
import type {CatalogRepository,ProductFilters} from '../../application/ports/CatalogRepository.js';
const cats: Category[]=[{id:'1',name:'Bebidas'},{id:'2',name:'Lácteos'},{id:'3',name:'Abarrotes'},{id:'4',name:'Snacks y Dulces'},{id:'5',name:'Limpieza y Hogar'}];
const prefixes:Record<string,string>={'Bebidas':'BEB','Lácteos':'LAC','Abarrotes':'ABA','Snacks y Dulces':'SNK','Limpieza y Hogar':'LIM'};
export class MemoryCatalogRepository implements CatalogRepository {
 private items:ProductOutput[]=[];private lastId=0;
 async categories(){return cats}
 async list(f:ProductFilters){let rows=this.items.filter(p=> (!f.q||[p.name,p.code,p.barcode].some(v=>String(v||'').toLowerCase().includes(f.q!.toLowerCase())))&&(!f.categoryId||p.categoryId===f.categoryId)&&(!f.status||f.status==='TODOS'||p.status===f.status));return {total:rows.length,items:rows.slice((f.page-1)*f.pageSize,f.page*f.pageSize)}}
 async get(id:string){return this.items.find(p=>p.id===id)??null}
 async create(input:ProductInput){const cat=cats.find(c=>c.id===input.categoryId);if(!cat)throw new DomainError('Categoría no encontrada.',404);if(input.barcode&&this.items.some(p=>p.barcode===input.barcode))throw new DomainError('El código de barras ya existe.',409);const prefix=prefixes[cat.name]??'PRO';const max=Math.max(0,...this.items.filter(p=>p.code.startsWith(prefix+'-')).map(p=>Number(p.code.slice(prefix.length+1))||0));const p:ProductOutput={...input,id:String(++this.lastId),categoryName:cat.name,code:`${prefix}-${String(max+1).padStart(3,'0')}`,status:'ACTIVO'};this.items.push(p);return p}
 async update(id:string,input:ProductInput){const p=this.items.find(x=>x.id===id);if(!p)throw new DomainError('Producto no encontrado.',404);const cat=cats.find(c=>c.id===input.categoryId);if(!cat)throw new DomainError('Categoría no encontrada.',404);if(this.items.some(x=>x.id!==id&&x.barcode&&x.barcode===input.barcode))throw new DomainError('El código de barras ya existe.',409);if(p.tracksExpiration!==input.tracksExpiration)throw new DomainError('El control de vencimiento se conserva después del registro en este miniproducto.');Object.assign(p,input,{categoryName:cat.name});return p}
 async setStatus(id:string,status:ProductStatus){const p=this.items.find(x=>x.id===id);if(!p)throw new DomainError('Producto no encontrado.',404);p.status=status;return p}
}
