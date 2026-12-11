--
-- PostgreSQL database dump
--

\restrict ZgjUlbkDUE6UqxInSPaBFohPVKyFRA0m3YHF2LfafA0v9ydKXZLafvDg9x9Vi2H

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: validate_stock_receipt_item_batch(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_stock_receipt_item_batch() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_tracks_expiration BOOLEAN;
BEGIN

    SELECT tracks_expiration
    INTO v_tracks_expiration
    FROM public.products
    WHERE id = NEW.product_id;

    -- Producto con control de vencimiento:
    -- debe indicar un lote.
    IF v_tracks_expiration = TRUE
       AND NEW.batch_id IS NULL THEN
        RAISE EXCEPTION
            'El producto requiere un lote';
    END IF;

    -- Producto sin control de vencimiento:
    -- no debe asociarse a un lote.
    IF v_tracks_expiration = FALSE
       AND NEW.batch_id IS NOT NULL THEN
        RAISE EXCEPTION
            'El producto no utiliza lotes';
    END IF;

    -- Validar producto y sucursal del lote.
    IF NEW.batch_id IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM public.batches b
           JOIN public.inventories i
               ON i.id = b.inventory_id
           JOIN public.stock_receipts sr
               ON sr.id = NEW.stock_receipt_id
           WHERE b.id = NEW.batch_id
             AND i.product_id = NEW.product_id
             AND i.branch_id = sr.branch_id
       ) THEN
        RAISE EXCEPTION
            'El lote no corresponde al producto y sucursal de la entrada';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: validate_stock_transfer_item_batch(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_stock_transfer_item_batch() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_tracks_expiration BOOLEAN;
BEGIN

    SELECT tracks_expiration
    INTO v_tracks_expiration
    FROM public.products
    WHERE id = NEW.product_id;

    -- Si controla vencimientos, requiere lote.
    IF v_tracks_expiration = TRUE
       AND NEW.batch_id IS NULL THEN
        RAISE EXCEPTION
            'El producto requiere un lote';
    END IF;

    -- Si no controla vencimientos, no usa lote.
    IF v_tracks_expiration = FALSE
       AND NEW.batch_id IS NOT NULL THEN
        RAISE EXCEPTION
            'El producto no utiliza lotes';
    END IF;

    -- Validar producto y sucursal de origen.
    IF NEW.batch_id IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM public.batches b
           JOIN public.inventories i
               ON i.id = b.inventory_id
           JOIN public.stock_transfers st
               ON st.id = NEW.stock_transfer_id
           WHERE b.id = NEW.batch_id
             AND i.product_id = NEW.product_id
             AND i.branch_id = st.origin_branch_id
       ) THEN
        RAISE EXCEPTION
            'El lote no corresponde al producto y sucursal de origen';
    END IF;

    RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.batches (
    id bigint NOT NULL,
    inventory_id bigint NOT NULL,
    batch_code character varying(100) NOT NULL,
    expiration_date date NOT NULL,
    quantity_available numeric(7,3) DEFAULT 0 NOT NULL,
    CONSTRAINT batches_quantity_available_check CHECK ((quantity_available >= (0)::numeric))
);


--
-- Name: batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.batches ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: branches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.branches (
    id bigint NOT NULL,
    business_id bigint NOT NULL,
    code character varying(30) NOT NULL,
    name character varying(120) NOT NULL,
    address text NOT NULL,
    phone character varying(15),
    status character varying(12) DEFAULT 'ACTIVA'::character varying NOT NULL,
    ubigeo_code character varying(6),
    establishment_code character varying(4),
    tax_configuration character varying(40) DEFAULT 'GENERAL'::character varying NOT NULL,
    CONSTRAINT branches_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVA'::character varying, 'INACTIVA'::character varying])::text[]))),
    CONSTRAINT branches_tax_configuration_check CHECK (((tax_configuration)::text = ANY ((ARRAY['GENERAL'::character varying, 'AMAZONIA_CONDICIONAL'::character varying])::text[]))),
    CONSTRAINT branches_ubigeo_code_check CHECK (((ubigeo_code IS NULL) OR ((ubigeo_code)::text ~ '^[0-9]{6}$'::text)))
);


--
-- Name: COLUMN branches.tax_configuration; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.branches.tax_configuration IS 'Configuracion operativa; no concede exoneraciones de forma automatica.';


--
-- Name: branches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.branches ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.branches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: businesses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.businesses (
    id bigint NOT NULL,
    trade_name character varying(150) NOT NULL,
    legal_name character varying(200) NOT NULL,
    ruc character varying(11) NOT NULL,
    logo_url text,
    phone character varying(15),
    email character varying(150),
    tax_address text,
    tax_regime character varying(10) NOT NULL,
    CONSTRAINT businesses_ruc_check CHECK (((ruc)::text ~ '^[0-9]{11}$'::text)),
    CONSTRAINT businesses_tax_regime_check CHECK (((tax_regime)::text = ANY ((ARRAY['NRUS'::character varying, 'RER'::character varying, 'RMT'::character varying, 'GENERAL'::character varying])::text[])))
);


--
-- Name: businesses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.businesses ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.businesses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: cash_registers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cash_registers (
    id bigint NOT NULL,
    branch_id bigint NOT NULL,
    code character varying(30) NOT NULL,
    name character varying(100) NOT NULL,
    status character varying(12) DEFAULT 'ACTIVA'::character varying NOT NULL,
    CONSTRAINT cash_registers_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVA'::character varying, 'INACTIVA'::character varying])::text[])))
);


--
-- Name: cash_registers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.cash_registers ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cash_registers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: cash_shifts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cash_shifts (
    id bigint NOT NULL,
    cash_register_id bigint NOT NULL,
    user_id bigint NOT NULL,
    opened_at timestamp with time zone DEFAULT now() NOT NULL,
    closed_at timestamp with time zone,
    opening_cash numeric(10,2) DEFAULT 0 NOT NULL,
    counted_cash numeric(10,2),
    CONSTRAINT cash_shifts_check CHECK (((closed_at IS NULL) OR (closed_at >= opened_at))),
    CONSTRAINT cash_shifts_closure_consistency_chk CHECK ((((closed_at IS NULL) AND (counted_cash IS NULL)) OR ((closed_at IS NOT NULL) AND (counted_cash IS NOT NULL)))),
    CONSTRAINT cash_shifts_counted_cash_check CHECK (((counted_cash IS NULL) OR (counted_cash >= (0)::numeric))),
    CONSTRAINT cash_shifts_opening_cash_check CHECK ((opening_cash >= (0)::numeric))
);


--
-- Name: COLUMN cash_shifts.closed_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cash_shifts.closed_at IS 'NULL: turno ABIERTO; no NULL: turno CERRADO. Estado derivado; no almacenar status.';


--
-- Name: COLUMN cash_shifts.counted_cash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.cash_shifts.counted_cash IS 'NULL en turno ABIERTO. Obligatorio al cerrar, junto con closed_at.';


--
-- Name: cash_shifts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.cash_shifts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cash_shifts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.categories (
    id bigint NOT NULL,
    name character varying(100) NOT NULL,
    description text
);


--
-- Name: categories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.categories ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.categories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: customers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.customers (
    id bigint NOT NULL,
    document_type character varying(15) NOT NULL,
    document_number character varying(20) NOT NULL,
    legal_name character varying(200) NOT NULL,
    phone character varying(15),
    email character varying(150)
);


--
-- Name: customers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.customers ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.customers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: departments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.departments (
    code character varying(2) NOT NULL,
    name character varying(100) NOT NULL,
    CONSTRAINT departments_code_format_chk CHECK (((code)::text ~ '^[0-9]{2}$'::text))
);


--
-- Name: districts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.districts (
    code character varying(6) NOT NULL,
    province_code character varying(4) NOT NULL,
    name character varying(100) NOT NULL,
    CONSTRAINT districts_code_format_chk CHECK (((code)::text ~ '^[0-9]{6}$'::text)),
    CONSTRAINT districts_province_prefix_chk CHECK (("left"((code)::text, 4) = (province_code)::text))
);


--
-- Name: inventories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventories (
    id bigint NOT NULL,
    branch_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity_on_hand numeric(7,3) DEFAULT 0 NOT NULL,
    minimum_stock numeric(7,3) DEFAULT 0 NOT NULL,
    CONSTRAINT inventories_minimum_stock_check CHECK ((minimum_stock >= (0)::numeric)),
    CONSTRAINT inventories_quantity_on_hand_check CHECK ((quantity_on_hand >= (0)::numeric))
);


--
-- Name: inventories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.inventories ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.inventories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: inventory_movements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventory_movements (
    id bigint NOT NULL,
    inventory_id bigint NOT NULL,
    batch_id bigint,
    user_id bigint NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    movement_type character varying(10) NOT NULL,
    quantity numeric(7,3) NOT NULL,
    reason character varying(50) NOT NULL,
    sale_item_id bigint,
    stock_receipt_item_id bigint,
    stock_transfer_item_id bigint,
    CONSTRAINT inventory_movements_check CHECK ((((movement_type)::text = 'AJUSTE'::text) OR (quantity > (0)::numeric))),
    CONSTRAINT inventory_movements_movement_type_check CHECK (((movement_type)::text = ANY ((ARRAY['ENTRADA'::character varying, 'SALIDA'::character varying, 'AJUSTE'::character varying])::text[]))),
    CONSTRAINT inventory_movements_one_source_chk CHECK ((num_nonnulls(sale_item_id, stock_receipt_item_id, stock_transfer_item_id) <= 1)),
    CONSTRAINT inventory_movements_quantity_check CHECK ((quantity <> (0)::numeric))
);


--
-- Name: COLUMN inventory_movements.quantity; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.inventory_movements.quantity IS 'ENTRADA y SALIDA: positivo. AJUSTE: con signo. Un mismo movimiento no debe aplicarse dos veces.';


--
-- Name: COLUMN inventory_movements.sale_item_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.inventory_movements.sale_item_id IS 'Linea de venta que origino este movimiento (salida por venta).';


--
-- Name: COLUMN inventory_movements.stock_receipt_item_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.inventory_movements.stock_receipt_item_id IS 'Linea de recepcion que origino este movimiento (entrada por abastecimiento).';


--
-- Name: COLUMN inventory_movements.stock_transfer_item_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.inventory_movements.stock_transfer_item_id IS 'Linea de traslado que origino este movimiento (salida o entrada).';


--
-- Name: inventory_movements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.inventory_movements ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.inventory_movements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id bigint NOT NULL,
    sale_id bigint NOT NULL,
    amount numeric(10,2) NOT NULL,
    payment_method character varying(15) NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    cash_received numeric(10,2),
    CONSTRAINT payments_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT payments_check CHECK (((((payment_method)::text = 'EFECTIVO'::text) AND (cash_received IS NOT NULL) AND (cash_received >= amount)) OR (((payment_method)::text <> 'EFECTIVO'::text) AND (cash_received IS NULL)))),
    CONSTRAINT payments_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['EFECTIVO'::character varying, 'TARJETA'::character varying, 'YAPE'::character varying, 'PLIN'::character varying, 'TRANSFERENCIA'::character varying])::text[])))
);


--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.payments ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: permission_role; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permission_role (
    permission_id bigint NOT NULL,
    role_id bigint NOT NULL
);


--
-- Name: TABLE permission_role; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.permission_role IS 'N:M junction. Each user has one role through users.role_id.';


--
-- Name: permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permissions (
    id bigint NOT NULL,
    name character varying(100) NOT NULL,
    description text
);


--
-- Name: permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.permissions ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.products (
    id bigint NOT NULL,
    category_id bigint NOT NULL,
    code character varying(50) NOT NULL,
    barcode character varying(20),
    name character varying(160) NOT NULL,
    description text,
    unit_of_measure character varying(12) DEFAULT 'NIU'::character varying NOT NULL,
    sale_price numeric(6,2) NOT NULL,
    promotional_price numeric(6,2),
    promotion_start_at timestamp with time zone,
    promotion_end_at timestamp with time zone,
    image_url text,
    status character varying(12) DEFAULT 'ACTIVO'::character varying NOT NULL,
    tracks_expiration boolean DEFAULT false NOT NULL,
    default_vat_affectation character varying(15) DEFAULT 'GRAVADO'::character varying NOT NULL,
    CONSTRAINT products_check CHECK (((promotional_price IS NULL) OR ((promotional_price > (0)::numeric) AND (promotional_price <= sale_price)))),
    CONSTRAINT products_check1 CHECK ((((promotional_price IS NULL) AND (promotion_start_at IS NULL) AND (promotion_end_at IS NULL)) OR ((promotional_price IS NOT NULL) AND (promotion_start_at IS NOT NULL) AND (promotion_end_at IS NOT NULL) AND (promotion_start_at < promotion_end_at)))),
    CONSTRAINT products_default_vat_affectation_check CHECK (((default_vat_affectation)::text = ANY ((ARRAY['GRAVADO'::character varying, 'EXONERADO'::character varying, 'INAFECTO'::character varying])::text[]))),
    CONSTRAINT products_sale_price_check CHECK ((sale_price > (0)::numeric)),
    CONSTRAINT products_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: COLUMN products.default_vat_affectation; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.products.default_vat_affectation IS 'Afectacion predeterminada; puede variar legalmente segun la operacion.';


--
-- Name: products_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.products ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.products_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: provinces; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.provinces (
    code character varying(4) NOT NULL,
    department_code character varying(2) NOT NULL,
    name character varying(100) NOT NULL,
    CONSTRAINT provinces_code_format_chk CHECK (((code)::text ~ '^[0-9]{4}$'::text)),
    CONSTRAINT provinces_department_prefix_chk CHECK (("left"((code)::text, 2) = (department_code)::text))
);


--
-- Name: receipt_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.receipt_documents (
    id bigint NOT NULL,
    receipt_id bigint NOT NULL,
    receipt_series_id bigint NOT NULL,
    number bigint NOT NULL,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    status character varying(32) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    xml_reference text,
    xml_sha256 character varying(64),
    is_current boolean DEFAULT true NOT NULL,
    CONSTRAINT receipt_documents_hash_chk CHECK (((xml_sha256 IS NULL) OR ((xml_sha256)::text ~ '^[0-9a-fA-F]{64}$'::text))),
    CONSTRAINT receipt_documents_number_chk CHECK (((number >= 1) AND (number <= 99999999))),
    CONSTRAINT receipt_documents_status_chk CHECK (((status)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'ENVIADO'::character varying, 'ACEPTADO'::character varying, 'ACEPTADO_CON_OBSERVACION'::character varying, 'RECHAZADO'::character varying, 'ANULADO'::character varying])::text[])))
);


--
-- Name: TABLE receipt_documents; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.receipt_documents IS 'Documentos individuales del comprobante principal; nunca borrar un rechazado.';


--
-- Name: COLUMN receipt_documents.is_current; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.receipt_documents.is_current IS 'Documento actual de esta cabecera. Unico por receipt_id mediante indice parcial.';


--
-- Name: receipt_documents_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.receipt_documents ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.receipt_documents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: receipt_send_attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.receipt_send_attempts (
    id bigint NOT NULL,
    receipt_document_id bigint NOT NULL,
    attempt_number integer NOT NULL,
    sent_at timestamp with time zone DEFAULT now() NOT NULL,
    responded_at timestamp with time zone,
    channel character varying(30),
    communication_status character varying(25) NOT NULL,
    response_status character varying(32),
    response_code character varying(50),
    response_message text,
    ticket character varying(120),
    request_sha256 character varying(64),
    cdr_reference text,
    CONSTRAINT receipt_send_attempts_communication_chk CHECK (((communication_status)::text = ANY ((ARRAY['SIN_RESPUESTA'::character varying, 'RESPUESTA_RECIBIDA'::character varying, 'ERROR_COMUNICACION'::character varying])::text[]))),
    CONSTRAINT receipt_send_attempts_hash_chk CHECK (((request_sha256 IS NULL) OR ((request_sha256)::text ~ '^[0-9a-fA-F]{64}$'::text))),
    CONSTRAINT receipt_send_attempts_number_chk CHECK ((attempt_number > 0)),
    CONSTRAINT receipt_send_attempts_response_chk CHECK (((response_status IS NULL) OR (((communication_status)::text = 'RESPUESTA_RECIBIDA'::text) AND ((response_status)::text = ANY ((ARRAY['ACEPTADO'::character varying, 'ACEPTADO_CON_OBSERVACION'::character varying, 'RECHAZADO'::character varying])::text[]))))),
    CONSTRAINT receipt_send_attempts_response_time_chk CHECK (((responded_at IS NULL) OR (responded_at >= sent_at)))
);


--
-- Name: receipt_send_attempts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.receipt_send_attempts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.receipt_send_attempts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: receipt_series; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.receipt_series (
    id bigint NOT NULL,
    branch_id bigint NOT NULL,
    receipt_type character varying(12) NOT NULL,
    series character varying(4) NOT NULL,
    last_number bigint DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    CONSTRAINT receipt_series_format_chk CHECK (((((receipt_type)::text = 'BOLETA'::text) AND ((series)::text ~ '^B[A-Z0-9]{3}$'::text)) OR (((receipt_type)::text = 'FACTURA'::text) AND ((series)::text ~ '^F[A-Z0-9]{3}$'::text)))),
    CONSTRAINT receipt_series_number_chk CHECK (((last_number >= 0) AND (last_number <= 99999999))),
    CONSTRAINT receipt_series_type_chk CHECK (((receipt_type)::text = ANY ((ARRAY['BOLETA'::character varying, 'FACTURA'::character varying])::text[])))
);


--
-- Name: TABLE receipt_series; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.receipt_series IS 'Series de boleta y factura por sucursal; correlativo independiente por serie.';


--
-- Name: COLUMN receipt_series.last_number; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.receipt_series.last_number IS 'Ultimo correlativo reservado y confirmado por el sistema; asignacion atomica.';


--
-- Name: receipt_series_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.receipt_series ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.receipt_series_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: receipts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.receipts (
    id bigint NOT NULL,
    sale_id bigint NOT NULL
);


--
-- Name: TABLE receipts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.receipts IS 'Cabecera logica unica por venta. Datos tributarios en receipt_documents y receipt_series.';


--
-- Name: receipts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.receipts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.receipts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.roles (
    id bigint NOT NULL,
    name character varying(80) NOT NULL,
    description text,
    status character varying(12) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT roles_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: roles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.roles ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: sale_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_items (
    id bigint NOT NULL,
    sale_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity numeric(7,3) NOT NULL,
    unit_price numeric(6,2) NOT NULL,
    unit_discount numeric(6,2) DEFAULT 0 NOT NULL,
    vat_affectation character varying(15) NOT NULL,
    vat_rate numeric(5,2) NOT NULL,
    CONSTRAINT sale_items_check CHECK (((unit_discount >= (0)::numeric) AND (unit_discount < unit_price))),
    CONSTRAINT sale_items_effective_line_positive_chk CHECK ((round((quantity * (unit_price - unit_discount)), 2) > (0)::numeric)),
    CONSTRAINT sale_items_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT sale_items_unit_price_check CHECK ((unit_price > (0)::numeric)),
    CONSTRAINT sale_items_vat_affectation_chk CHECK (((vat_affectation)::text = ANY ((ARRAY['GRAVADO'::character varying, 'EXONERADO'::character varying, 'INAFECTO'::character varying])::text[]))),
    CONSTRAINT sale_items_vat_affectation_rate_chk CHECK (((((vat_affectation)::text = 'GRAVADO'::text) AND (vat_rate > (0)::numeric)) OR (((vat_affectation)::text = ANY ((ARRAY['EXONERADO'::character varying, 'INAFECTO'::character varying])::text[])) AND (vat_rate = (0)::numeric)))),
    CONSTRAINT sale_items_vat_rate_chk CHECK (((vat_rate >= (0)::numeric) AND (vat_rate <= (100)::numeric)))
);


--
-- Name: COLUMN sale_items.vat_affectation; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sale_items.vat_affectation IS 'Afectacion aplicada a esta linea en la venta; instantanea historica.';


--
-- Name: COLUMN sale_items.vat_rate; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sale_items.vat_rate IS 'Tasa porcentual aplicada a la linea, p. ej. 18.00; no implica tasa global fija.';


--
-- Name: sale_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.sale_items ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.sale_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: sales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sales (
    id bigint NOT NULL,
    cash_shift_id bigint NOT NULL,
    customer_id bigint,
    number bigint NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    status character varying(12) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    CONSTRAINT sales_status_check CHECK (((status)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'COMPLETADA'::character varying, 'CANCELADA'::character varying])::text[])))
);


--
-- Name: sales_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.sales ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.sales_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: sales_number_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.sales ALTER COLUMN number ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.sales_number_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: stock_receipt_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_receipt_items (
    id bigint NOT NULL,
    stock_receipt_id bigint NOT NULL,
    product_id bigint NOT NULL,
    batch_id bigint,
    quantity numeric(7,3) NOT NULL,
    unit_cost numeric(7,4) NOT NULL,
    CONSTRAINT stock_receipt_items_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT stock_receipt_items_unit_cost_check CHECK ((unit_cost >= (0)::numeric))
);


--
-- Name: stock_receipt_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.stock_receipt_items ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.stock_receipt_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: stock_receipts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_receipts (
    id bigint NOT NULL,
    branch_id bigint NOT NULL,
    supplier_id bigint NOT NULL,
    user_id bigint NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL,
    document_type character varying(40),
    document_number character varying(50),
    notes text,
    status character varying(12) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    confirmed_at timestamp with time zone,
    CONSTRAINT stock_receipts_confirmed_after_registered_chk CHECK (((confirmed_at IS NULL) OR (confirmed_at >= received_at))),
    CONSTRAINT stock_receipts_confirmed_at_chk CHECK (((((status)::text = 'RECIBIDA'::text) AND (confirmed_at IS NOT NULL)) OR (((status)::text <> 'RECIBIDA'::text) AND (confirmed_at IS NULL)))),
    CONSTRAINT stock_receipts_status_check CHECK (((status)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'RECIBIDA'::character varying, 'ANULADA'::character varying])::text[])))
);


--
-- Name: COLUMN stock_receipts.received_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.stock_receipts.received_at IS 'Fecha de registro inicial de la entrada (nombre legado). No confirma stock.';


--
-- Name: COLUMN stock_receipts.confirmed_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.stock_receipts.confirmed_at IS 'Fecha efectiva de confirmacion RECIBIDA; debe coincidir con la entrada de stock.';


--
-- Name: stock_receipts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.stock_receipts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.stock_receipts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: stock_transfer_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_transfer_items (
    id bigint NOT NULL,
    stock_transfer_id bigint NOT NULL,
    product_id bigint NOT NULL,
    batch_id bigint,
    quantity numeric(7,3) NOT NULL,
    CONSTRAINT stock_transfer_items_quantity_check CHECK ((quantity > (0)::numeric))
);


--
-- Name: stock_transfer_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.stock_transfer_items ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.stock_transfer_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: stock_transfers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_transfers (
    id bigint NOT NULL,
    origin_branch_id bigint NOT NULL,
    destination_branch_id bigint NOT NULL,
    user_id bigint NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    reason character varying(50),
    status character varying(15) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    notes text,
    CONSTRAINT stock_transfers_check CHECK ((origin_branch_id <> destination_branch_id)),
    CONSTRAINT stock_transfers_status_check CHECK (((status)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'EN_TRANSITO'::character varying, 'RECIBIDA'::character varying, 'CANCELADA'::character varying])::text[])))
);


--
-- Name: stock_transfers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.stock_transfers ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.stock_transfers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: supplier_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.supplier_categories (
    supplier_id bigint NOT NULL,
    category_id bigint NOT NULL
);


--
-- Name: TABLE supplier_categories; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.supplier_categories IS 'Categorias que un proveedor declara poder abastecer; no equivale a compras realizadas.';


--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suppliers (
    id bigint NOT NULL,
    ruc character varying(11) NOT NULL,
    legal_name character varying(200) NOT NULL,
    phone character varying(15),
    email character varying(150),
    address text,
    legal_representative_name character varying(160) NOT NULL,
    CONSTRAINT suppliers_legal_representative_nonblank_chk CHECK ((btrim((legal_representative_name)::text) <> ''::text)),
    CONSTRAINT suppliers_ruc_check CHECK (((ruc)::text ~ '^[0-9]{11}$'::text))
);


--
-- Name: COLUMN suppliers.legal_representative_name; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.suppliers.legal_representative_name IS 'Nombre obligatorio y no vacío del representante legal del proveedor.';


--
-- Name: suppliers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.suppliers ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.suppliers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    branch_id bigint NOT NULL,
    role_id bigint NOT NULL,
    username character varying(30) NOT NULL,
    name character varying(60) NOT NULL,
    last_name character varying(100) NOT NULL,
    phone character varying(15),
    status character varying(12) DEFAULT 'ACTIVO'::character varying NOT NULL,
    password_hash text NOT NULL,
    created_by_user_id bigint,
    CONSTRAINT users_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: COLUMN users.created_by_user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.users.created_by_user_id IS 'Usuario que registro esta cuenta. NULL para cuenta inicial o migrada.';


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.users ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: v_payment_details; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_payment_details AS
 SELECT id,
    sale_id,
    amount,
    payment_method,
    occurred_at,
    cash_received,
        CASE
            WHEN ((payment_method)::text = 'EFECTIVO'::text) THEN round((cash_received - amount), 2)
            ELSE NULL::numeric
        END AS change_due
   FROM public.payments p;


--
-- Name: v_sale_item_amounts; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_sale_item_amounts AS
 SELECT si.id AS sale_item_id,
    si.sale_id,
    si.product_id,
    si.quantity,
    si.unit_price,
    si.unit_discount,
    si.vat_affectation,
    si.vat_rate,
    gross.line_total,
    base.net_amount,
    (gross.line_total - base.net_amount) AS vat_amount
   FROM ((public.sale_items si
     CROSS JOIN LATERAL ( SELECT round((si.quantity * (si.unit_price - si.unit_discount)), 2) AS line_total) gross)
     CROSS JOIN LATERAL ( SELECT
                CASE
                    WHEN ((si.vat_affectation)::text = 'GRAVADO'::text) THEN round((gross.line_total / ((1)::numeric + (si.vat_rate / (100)::numeric))), 2)
                    ELSE gross.line_total
                END AS net_amount) base);


--
-- Name: VIEW v_sale_item_amounts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_sale_item_amounts IS 'Precio bruto, base e impuesto calculados por linea desde datos historicos guardados.';


--
-- Name: v_sale_totals; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_sale_totals AS
 SELECT s.id AS sale_id,
    COALESCE(sum(a.net_amount), (0)::numeric) AS net_subtotal,
    COALESCE(sum(a.vat_amount), (0)::numeric) AS vat_amount,
    COALESCE(sum(a.line_total), (0)::numeric) AS total
   FROM (public.sales s
     LEFT JOIN public.v_sale_item_amounts a ON ((a.sale_id = s.id)))
  GROUP BY s.id;


--
-- Name: VIEW v_sale_totals; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.v_sale_totals IS 'Importes calculados desde las lineas; no se duplican fisicamente en sales.';


--
-- Name: v_stock_receipt_item_totals; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_stock_receipt_item_totals AS
 SELECT id,
    stock_receipt_id,
    product_id,
    batch_id,
    quantity,
    unit_cost,
    round((quantity * unit_cost), 2) AS line_total
   FROM public.stock_receipt_items sri;


--
-- Name: batches batches_inventory_id_batch_code_expiration_date_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_inventory_id_batch_code_expiration_date_key UNIQUE (inventory_id, batch_code, expiration_date);


--
-- Name: batches batches_inventory_id_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_inventory_id_id_key UNIQUE (inventory_id, id);


--
-- Name: batches batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_pkey PRIMARY KEY (id);


--
-- Name: branches branches_business_id_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_business_id_code_key UNIQUE (business_id, code);


--
-- Name: branches branches_business_id_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_business_id_id_key UNIQUE (business_id, id);


--
-- Name: branches branches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_pkey PRIMARY KEY (id);


--
-- Name: businesses businesses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.businesses
    ADD CONSTRAINT businesses_pkey PRIMARY KEY (id);


--
-- Name: businesses businesses_ruc_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.businesses
    ADD CONSTRAINT businesses_ruc_key UNIQUE (ruc);


--
-- Name: cash_registers cash_registers_branch_id_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cash_registers
    ADD CONSTRAINT cash_registers_branch_id_code_key UNIQUE (branch_id, code);


--
-- Name: cash_registers cash_registers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cash_registers
    ADD CONSTRAINT cash_registers_pkey PRIMARY KEY (id);


--
-- Name: cash_shifts cash_shifts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cash_shifts
    ADD CONSTRAINT cash_shifts_pkey PRIMARY KEY (id);


--
-- Name: categories categories_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_name_key UNIQUE (name);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (id);


--
-- Name: customers customers_document_type_document_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_document_type_document_number_key UNIQUE (document_type, document_number);


--
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (id);


--
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (code);


--
-- Name: districts districts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.districts
    ADD CONSTRAINT districts_pkey PRIMARY KEY (code);


--
-- Name: inventories inventories_branch_id_product_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventories
    ADD CONSTRAINT inventories_branch_id_product_id_key UNIQUE (branch_id, product_id);


--
-- Name: inventories inventories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventories
    ADD CONSTRAINT inventories_pkey PRIMARY KEY (id);


--
-- Name: inventory_movements inventory_movements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: permission_role permission_role_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permission_role
    ADD CONSTRAINT permission_role_pkey PRIMARY KEY (permission_id, role_id);


--
-- Name: permissions permissions_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_name_key UNIQUE (name);


--
-- Name: permissions permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_pkey PRIMARY KEY (id);


--
-- Name: products products_barcode_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_barcode_key UNIQUE (barcode);


--
-- Name: products products_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_code_key UNIQUE (code);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);


--
-- Name: provinces provinces_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_pkey PRIMARY KEY (code);


--
-- Name: receipt_documents receipt_documents_identity_uq; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_documents
    ADD CONSTRAINT receipt_documents_identity_uq UNIQUE (receipt_series_id, number);


--
-- Name: receipt_documents receipt_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_documents
    ADD CONSTRAINT receipt_documents_pkey PRIMARY KEY (id);


--
-- Name: receipt_send_attempts receipt_send_attempts_document_number_uq; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_send_attempts
    ADD CONSTRAINT receipt_send_attempts_document_number_uq UNIQUE (receipt_document_id, attempt_number);


--
-- Name: receipt_send_attempts receipt_send_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_send_attempts
    ADD CONSTRAINT receipt_send_attempts_pkey PRIMARY KEY (id);


--
-- Name: receipt_series receipt_series_branch_type_uq; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_series
    ADD CONSTRAINT receipt_series_branch_type_uq UNIQUE (branch_id, receipt_type);


--
-- Name: receipt_series receipt_series_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_series
    ADD CONSTRAINT receipt_series_pkey PRIMARY KEY (id);


--
-- Name: receipt_series receipt_series_type_series_uq; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_series
    ADD CONSTRAINT receipt_series_type_series_uq UNIQUE (receipt_type, series);


--
-- Name: receipts receipts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT receipts_pkey PRIMARY KEY (id);


--
-- Name: receipts receipts_sale_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT receipts_sale_id_key UNIQUE (sale_id);


--
-- Name: roles roles_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_name_key UNIQUE (name);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: sale_items sale_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_items
    ADD CONSTRAINT sale_items_pkey PRIMARY KEY (id);


--
-- Name: sales sales_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_number_key UNIQUE (number);


--
-- Name: sales sales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_pkey PRIMARY KEY (id);


--
-- Name: stock_receipt_items stock_receipt_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipt_items
    ADD CONSTRAINT stock_receipt_items_pkey PRIMARY KEY (id);


--
-- Name: stock_receipts stock_receipts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipts
    ADD CONSTRAINT stock_receipts_pkey PRIMARY KEY (id);


--
-- Name: stock_transfer_items stock_transfer_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfer_items
    ADD CONSTRAINT stock_transfer_items_pkey PRIMARY KEY (id);


--
-- Name: stock_transfers stock_transfers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfers
    ADD CONSTRAINT stock_transfers_pkey PRIMARY KEY (id);


--
-- Name: supplier_categories supplier_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_categories
    ADD CONSTRAINT supplier_categories_pkey PRIMARY KEY (supplier_id, category_id);


--
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (id);


--
-- Name: suppliers suppliers_ruc_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_ruc_key UNIQUE (ruc);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: users users_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- Name: districts_province_code_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX districts_province_code_idx ON public.districts USING btree (province_code);


--
-- Name: idx_batches_fefo; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_batches_fefo ON public.batches USING btree (inventory_id, expiration_date, id) WHERE (quantity_available > (0)::numeric);


--
-- Name: idx_branches_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_branches_business_id ON public.branches USING btree (business_id);


--
-- Name: idx_cash_registers_branch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cash_registers_branch_id ON public.cash_registers USING btree (branch_id);


--
-- Name: idx_cash_shifts_register_opened_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cash_shifts_register_opened_at ON public.cash_shifts USING btree (cash_register_id, opened_at DESC);


--
-- Name: idx_cash_shifts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cash_shifts_user_id ON public.cash_shifts USING btree (user_id);


--
-- Name: idx_inventories_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventories_product_id ON public.inventories USING btree (product_id);


--
-- Name: idx_inventory_movements_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventory_movements_batch_id ON public.inventory_movements USING btree (batch_id) WHERE (batch_id IS NOT NULL);


--
-- Name: idx_inventory_movements_inventory_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventory_movements_inventory_date ON public.inventory_movements USING btree (inventory_id, occurred_at DESC);


--
-- Name: idx_inventory_movements_sale_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventory_movements_sale_item_id ON public.inventory_movements USING btree (sale_item_id) WHERE (sale_item_id IS NOT NULL);


--
-- Name: idx_inventory_movements_stock_receipt_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventory_movements_stock_receipt_item_id ON public.inventory_movements USING btree (stock_receipt_item_id) WHERE (stock_receipt_item_id IS NOT NULL);


--
-- Name: idx_inventory_movements_stock_transfer_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventory_movements_stock_transfer_item_id ON public.inventory_movements USING btree (stock_transfer_item_id) WHERE (stock_transfer_item_id IS NOT NULL);


--
-- Name: idx_inventory_movements_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_inventory_movements_user_id ON public.inventory_movements USING btree (user_id);


--
-- Name: idx_payments_sale_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_sale_id ON public.payments USING btree (sale_id);


--
-- Name: idx_permission_role_role_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_permission_role_role_id ON public.permission_role USING btree (role_id);


--
-- Name: idx_products_category_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_products_category_id ON public.products USING btree (category_id);


--
-- Name: idx_receipt_documents_receipt_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_receipt_documents_receipt_id ON public.receipt_documents USING btree (receipt_id);


--
-- Name: idx_receipt_send_attempts_document_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_receipt_send_attempts_document_id ON public.receipt_send_attempts USING btree (receipt_document_id);


--
-- Name: idx_sale_items_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sale_items_product_id ON public.sale_items USING btree (product_id);


--
-- Name: idx_sale_items_sale_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sale_items_sale_id ON public.sale_items USING btree (sale_id);


--
-- Name: idx_sales_customer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sales_customer_id ON public.sales USING btree (customer_id);


--
-- Name: idx_sales_occurred_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sales_occurred_at ON public.sales USING btree (occurred_at DESC);


--
-- Name: idx_sales_shift_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sales_shift_id ON public.sales USING btree (cash_shift_id);


--
-- Name: idx_stock_receipt_items_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_receipt_items_batch_id ON public.stock_receipt_items USING btree (batch_id);


--
-- Name: idx_stock_receipt_items_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_receipt_items_product_id ON public.stock_receipt_items USING btree (product_id);


--
-- Name: idx_stock_receipt_items_receipt_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_receipt_items_receipt_id ON public.stock_receipt_items USING btree (stock_receipt_id);


--
-- Name: idx_stock_receipts_branch_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_receipts_branch_date ON public.stock_receipts USING btree (branch_id, received_at DESC);


--
-- Name: idx_stock_receipts_supplier_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_receipts_supplier_id ON public.stock_receipts USING btree (supplier_id);


--
-- Name: idx_stock_receipts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_receipts_user_id ON public.stock_receipts USING btree (user_id);


--
-- Name: idx_stock_transfer_items_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_transfer_items_batch_id ON public.stock_transfer_items USING btree (batch_id);


--
-- Name: idx_stock_transfer_items_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_transfer_items_product_id ON public.stock_transfer_items USING btree (product_id);


--
-- Name: idx_stock_transfer_items_transfer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_transfer_items_transfer_id ON public.stock_transfer_items USING btree (stock_transfer_id);


--
-- Name: idx_stock_transfers_destination_branch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_transfers_destination_branch_id ON public.stock_transfers USING btree (destination_branch_id);


--
-- Name: idx_stock_transfers_origin_branch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_transfers_origin_branch_id ON public.stock_transfers USING btree (origin_branch_id);


--
-- Name: idx_stock_transfers_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stock_transfers_user_id ON public.stock_transfers USING btree (user_id);


--
-- Name: idx_users_branch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_branch_id ON public.users USING btree (branch_id);


--
-- Name: idx_users_created_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_created_by_user_id ON public.users USING btree (created_by_user_id);


--
-- Name: idx_users_role_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_role_id ON public.users USING btree (role_id);


--
-- Name: provinces_department_code_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX provinces_department_code_idx ON public.provinces USING btree (department_code);


--
-- Name: supplier_categories_category_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX supplier_categories_category_id_idx ON public.supplier_categories USING btree (category_id);


--
-- Name: uq_cash_shifts_one_open_per_register; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_cash_shifts_one_open_per_register ON public.cash_shifts USING btree (cash_register_id) WHERE (closed_at IS NULL);


--
-- Name: uq_cash_shifts_one_open_per_user; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_cash_shifts_one_open_per_user ON public.cash_shifts USING btree (user_id) WHERE (closed_at IS NULL);


--
-- Name: uq_receipt_documents_one_current; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_receipt_documents_one_current ON public.receipt_documents USING btree (receipt_id) WHERE (is_current = true);


--
-- Name: stock_receipt_items trg_validate_stock_receipt_item_batch; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validate_stock_receipt_item_batch BEFORE INSERT OR UPDATE OF batch_id, product_id, stock_receipt_id ON public.stock_receipt_items FOR EACH ROW EXECUTE FUNCTION public.validate_stock_receipt_item_batch();


--
-- Name: stock_transfer_items trg_validate_stock_transfer_item_batch; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validate_stock_transfer_item_batch BEFORE INSERT OR UPDATE OF batch_id, product_id, stock_transfer_id ON public.stock_transfer_items FOR EACH ROW EXECUTE FUNCTION public.validate_stock_transfer_item_batch();


--
-- Name: batches batches_inventory_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_inventory_id_fkey FOREIGN KEY (inventory_id) REFERENCES public.inventories(id) ON DELETE RESTRICT;


--
-- Name: branches branches_business_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_business_id_fkey FOREIGN KEY (business_id) REFERENCES public.businesses(id) ON DELETE RESTRICT;


--
-- Name: branches branches_ubigeo_district_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_ubigeo_district_fk FOREIGN KEY (ubigeo_code) REFERENCES public.districts(code);


--
-- Name: cash_registers cash_registers_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cash_registers
    ADD CONSTRAINT cash_registers_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: cash_shifts cash_shifts_cash_register_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cash_shifts
    ADD CONSTRAINT cash_shifts_cash_register_id_fkey FOREIGN KEY (cash_register_id) REFERENCES public.cash_registers(id) ON DELETE RESTRICT;


--
-- Name: cash_shifts cash_shifts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cash_shifts
    ADD CONSTRAINT cash_shifts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: districts districts_province_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.districts
    ADD CONSTRAINT districts_province_fk FOREIGN KEY (province_code) REFERENCES public.provinces(code) ON DELETE RESTRICT;


--
-- Name: inventory_movements fk_inventory_movements_batch_inventory; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT fk_inventory_movements_batch_inventory FOREIGN KEY (inventory_id, batch_id) REFERENCES public.batches(inventory_id, id) ON DELETE RESTRICT;


--
-- Name: inventories inventories_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventories
    ADD CONSTRAINT inventories_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: inventories inventories_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventories
    ADD CONSTRAINT inventories_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE RESTRICT;


--
-- Name: inventory_movements inventory_movements_inventory_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_inventory_id_fkey FOREIGN KEY (inventory_id) REFERENCES public.inventories(id) ON DELETE RESTRICT;


--
-- Name: inventory_movements inventory_movements_sale_item_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_sale_item_id_fk FOREIGN KEY (sale_item_id) REFERENCES public.sale_items(id) ON DELETE RESTRICT;


--
-- Name: inventory_movements inventory_movements_stock_receipt_item_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_stock_receipt_item_id_fk FOREIGN KEY (stock_receipt_item_id) REFERENCES public.stock_receipt_items(id) ON DELETE RESTRICT;


--
-- Name: inventory_movements inventory_movements_stock_transfer_item_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_stock_transfer_item_id_fk FOREIGN KEY (stock_transfer_item_id) REFERENCES public.stock_transfer_items(id) ON DELETE RESTRICT;


--
-- Name: inventory_movements inventory_movements_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: payments payments_sale_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES public.sales(id) ON DELETE RESTRICT;


--
-- Name: permission_role permission_role_permission_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permission_role
    ADD CONSTRAINT permission_role_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES public.permissions(id) ON DELETE CASCADE;


--
-- Name: permission_role permission_role_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permission_role
    ADD CONSTRAINT permission_role_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id) ON DELETE CASCADE;


--
-- Name: products products_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id) ON DELETE RESTRICT;


--
-- Name: provinces provinces_department_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_department_fk FOREIGN KEY (department_code) REFERENCES public.departments(code) ON DELETE RESTRICT;


--
-- Name: receipt_documents receipt_documents_receipt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_documents
    ADD CONSTRAINT receipt_documents_receipt_id_fkey FOREIGN KEY (receipt_id) REFERENCES public.receipts(id) ON DELETE RESTRICT;


--
-- Name: receipt_documents receipt_documents_receipt_series_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_documents
    ADD CONSTRAINT receipt_documents_receipt_series_id_fk FOREIGN KEY (receipt_series_id) REFERENCES public.receipt_series(id) ON DELETE RESTRICT;


--
-- Name: receipt_send_attempts receipt_send_attempts_receipt_document_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_send_attempts
    ADD CONSTRAINT receipt_send_attempts_receipt_document_id_fkey FOREIGN KEY (receipt_document_id) REFERENCES public.receipt_documents(id) ON DELETE RESTRICT;


--
-- Name: receipts receipts_sale_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT receipts_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES public.sales(id) ON DELETE RESTRICT;


--
-- Name: sale_items sale_items_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_items
    ADD CONSTRAINT sale_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE RESTRICT;


--
-- Name: sale_items sale_items_sale_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_items
    ADD CONSTRAINT sale_items_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES public.sales(id) ON DELETE RESTRICT;


--
-- Name: sales sales_cash_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_cash_shift_id_fkey FOREIGN KEY (cash_shift_id) REFERENCES public.cash_shifts(id) ON DELETE RESTRICT;


--
-- Name: sales sales_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE RESTRICT;


--
-- Name: stock_receipt_items stock_receipt_items_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipt_items
    ADD CONSTRAINT stock_receipt_items_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE RESTRICT;


--
-- Name: stock_receipt_items stock_receipt_items_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipt_items
    ADD CONSTRAINT stock_receipt_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE RESTRICT;


--
-- Name: stock_receipt_items stock_receipt_items_stock_receipt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipt_items
    ADD CONSTRAINT stock_receipt_items_stock_receipt_id_fkey FOREIGN KEY (stock_receipt_id) REFERENCES public.stock_receipts(id) ON DELETE RESTRICT;


--
-- Name: stock_receipts stock_receipts_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipts
    ADD CONSTRAINT stock_receipts_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: stock_receipts stock_receipts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipts
    ADD CONSTRAINT stock_receipts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES public.suppliers(id) ON DELETE RESTRICT;


--
-- Name: stock_receipts stock_receipts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_receipts
    ADD CONSTRAINT stock_receipts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: stock_transfer_items stock_transfer_items_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfer_items
    ADD CONSTRAINT stock_transfer_items_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE RESTRICT;


--
-- Name: stock_transfer_items stock_transfer_items_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfer_items
    ADD CONSTRAINT stock_transfer_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE RESTRICT;


--
-- Name: stock_transfer_items stock_transfer_items_stock_transfer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfer_items
    ADD CONSTRAINT stock_transfer_items_stock_transfer_id_fkey FOREIGN KEY (stock_transfer_id) REFERENCES public.stock_transfers(id) ON DELETE RESTRICT;


--
-- Name: stock_transfers stock_transfers_destination_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfers
    ADD CONSTRAINT stock_transfers_destination_branch_id_fkey FOREIGN KEY (destination_branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: stock_transfers stock_transfers_origin_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfers
    ADD CONSTRAINT stock_transfers_origin_branch_id_fkey FOREIGN KEY (origin_branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: stock_transfers stock_transfers_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_transfers
    ADD CONSTRAINT stock_transfers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: supplier_categories supplier_categories_category_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_categories
    ADD CONSTRAINT supplier_categories_category_fk FOREIGN KEY (category_id) REFERENCES public.categories(id) ON DELETE RESTRICT;


--
-- Name: supplier_categories supplier_categories_supplier_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_categories
    ADD CONSTRAINT supplier_categories_supplier_fk FOREIGN KEY (supplier_id) REFERENCES public.suppliers(id) ON DELETE RESTRICT;


--
-- Name: users users_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: users users_created_by_user_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_created_by_user_id_fk FOREIGN KEY (created_by_user_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: users users_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id) ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict ZgjUlbkDUE6UqxInSPaBFohPVKyFRA0m3YHF2LfafA0v9ydKXZLafvDg9x9Vi2H

