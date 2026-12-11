export type ProductStatus = 'ACTIVO' | 'INACTIVO';
export type VatType = 'GRAVADO' | 'EXONERADO' | 'INAFECTO';
export type ProductInput = {
  categoryId: string;
  name: string;
  description?: string | null;
  barcode?: string | null;
  unitOfMeasure: string;
  salePrice: number;
  promotionalPrice?: number | null;
  promotionStartAt?: string | null;
  promotionEndAt?: string | null;
  imageUrl?: string | null;
  tracksExpiration: boolean;
  defaultVatAffectation: VatType;
};
export type ProductOutput = ProductInput & {
  id: string;
  code: string;
  categoryName: string;
  status: ProductStatus;
};
export type Category = { id: string; name: string };
export class DomainError extends Error {
  constructor(message: string, public readonly statusCode = 400) { super(message); }
}
export function validateProduct(data: ProductInput): ProductInput {
  if (!/^\d+$/.test(String(data.categoryId)) || Number(data.categoryId) <= 0) throw new DomainError('Seleccionar una categoría válida.');
  const name = String(data.name ?? '').trim();
  if (!name || name.length > 160) throw new DomainError('El nombre es obligatorio y no debe superar 160 caracteres.');
  const price = Number(data.salePrice);
  if (!Number.isFinite(price) || price <= 0 || price > 9999.99 || Math.abs(price * 100 - Math.round(price * 100)) > 1e-6) throw new DomainError('El precio debe ser mayor que cero, máximo S/ 9,999.99, con dos decimales.');
  const promo = data.promotionalPrice === null || data.promotionalPrice === undefined ? null : Number(data.promotionalPrice);
  if (promo !== null && (!Number.isFinite(promo) || promo <= 0 || promo > price || Math.abs(promo * 100 - Math.round(promo * 100)) > 1e-6)) throw new DomainError('El precio promocional debe ser positivo y no superar el precio normal.');
  if ((promo === null) !== !(data.promotionStartAt && data.promotionEndAt)) throw new DomainError('La promoción necesita precio y fechas de inicio y fin.');
  if (promo !== null && new Date(String(data.promotionStartAt)) >= new Date(String(data.promotionEndAt))) throw new DomainError('La promoción debe terminar después del inicio.');
  const unit = String(data.unitOfMeasure || 'NIU').trim().toUpperCase();
  if (!unit || unit.length > 12) throw new DomainError('La unidad de medida no es válida.');
  if (!['GRAVADO','EXONERADO','INAFECTO'].includes(data.defaultVatAffectation)) throw new DomainError('Afectación tributaria no válida.');
  const barcode = data.barcode ? String(data.barcode).trim() : null;
  if (barcode && barcode.length > 20) throw new DomainError('El código de barras supera 20 caracteres.');
  const image = data.imageUrl ? String(data.imageUrl).trim() : null;
  if (image && !/^https?:\/\//i.test(image)) throw new DomainError('La imagen debe tener una URL http/https.');
  return {categoryId: String(data.categoryId),name,description:data.description?.trim() || null,barcode,unitOfMeasure:unit,salePrice:price,promotionalPrice:promo,promotionStartAt:promo===null?null:String(data.promotionStartAt),promotionEndAt:promo===null?null:String(data.promotionEndAt),imageUrl:image,tracksExpiration:Boolean(data.tracksExpiration),defaultVatAffectation:data.defaultVatAffectation};
}
