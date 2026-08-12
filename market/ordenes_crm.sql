FECHA SALIDA DE MRKTPLACE 22 DE DICIEMBRE 2025

----------------------------
-- ORDENES SIN DUPLICADOS --
----------------------------

WITH base_orders AS (

SELECT
  DATE(fecha_Creacion) as fecha_creacion,
  SAFE_CAST(Id_Transaccion AS INT64) as id_transaccion,
  ID_Detalle_Transaccion as id_detalle_transaccion,
  ID_Carrito as id_carrito, 
  ID_Cliente as id_cliente, 
  nombre, 
  apellido, 
  genero, 
  tipo_de_Documento as tipo_de_documento,
  nro_Documento as nro_documento,
  segmento,
  email,
  tel_Contacto as telefono,
  provincia, 
  localidad,
  codigo_Postal as codigo_postal,
  ID_Direccion as id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_Tarjeta as tipo_tarjeta,
  cuotas,
  banco,
  subtotal_Sin_Descuento as subtotal_sin_descuento,
  subtotal_Con_Descuento as subtotal_con_descuento,
  total_Envio as total_envio, 
  total_Pagar as total_pagar,
  precio_unitario as precio_unitario,
  ID_Producto as id_producto,
  nombre_Producto as producto,
  sku_Producto as sku_producto,
  ID_Categoria as id_categoria,
  Categoria as categoria,
  cantidad_Producto as cantidad_producto,
  ID_Proveedor as id_proveedor,
  Proveedor as proveedor,
  ID_Transportista as id_transportista,
  ID_Estado as id_estado,
  estado,
  ultima_Actualizacion as ultima_actualizacion,
  PARTITIONDATE as partition_date,
  ROW_NUMBER() OVER (PARTITION BY SAFE_CAST(Id_Transaccion AS INT64), estado, ultima_Actualizacion, ID_Producto ORDER BY PARTITIONDATE ASC) as rn
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
)

SELECT
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_estado,
  estado,
  ultima_actualizacion,
  STRING_AGG(DISTINCT id_detalle_transaccion, ' | ') as id_detalle_transaccion,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  CASE 
  WHEN genero = 'Sr.' THEN 'M'
  WHEN genero = 'Sra.' THEN 'F'
  END AS genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario,
  STRING_AGG(DISTINCT id_producto, ' | ') as id_producto,
  STRING_AGG(DISTINCT producto, ' | ') as producto,
  STRING_AGG(DISTINCT sku_producto, ' | ') as sku_producto,
  STRING_AGG(DISTINCT id_categoria, ' | ') as id_categoria,
  STRING_AGG(DISTINCT categoria, ' | ') as categoria,
  STRING_AGG(DISTINCT cantidad_producto, ' | ') as cantidad_producto,
  id_proveedor,
  proveedor,
  id_transportista
FROM base_orders
WHERE rn = 1
  AND WHERE LOWER(nombre_Producto) NOT LIKE 'producto de prueba%'
--AND (categoria IS NULL OR TRIM(categoria) = '')
--AND (proveedor IS NULL OR TRIM(proveedor) = '')
--AND (nro_documento IS NULL OR TRIM(nro_documento) = '')
--AND (genero IS NULL OR TRIM(genero) = '')
GROUP BY 
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_estado,
  estado,
  id_proveedor,
  proveedor,
  id_transportista,
  ultima_actualizacion,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario
ORDER BY fecha_creacion DESC, id_transaccion DESC, ultima_actualizacion ASC;

 
-------------------------------------------------------------------------------
-- Ultima ingesta de las ordenes con flags de venta bruta, conciliada y neta --
-------------------------------------------------------------------------------

DECLARE v_ultima_partition DATE;
SET v_ultima_partition = (SELECT MAX(PARTITIONDATE) FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`);

WITH ultima_particion AS (
SELECT
  DATE(fecha_Creacion) as fecha_creacion,
  SAFE_CAST(Id_Transaccion AS INT64) as id_transaccion,
  ID_Detalle_Transaccion as id_detalle_transaccion,
  SAFE_CAST(ID_Carrito AS INT64) as id_carrito, 
  SAFE_CAST(ID_Cliente AS INT64) as id_cliente, 
  nombre, 
  apellido, 
  genero, 
  tipo_de_Documento as tipo_de_documento,
  nro_Documento as nro_documento,
  segmento,
  email,
  tel_Contacto as telefono,
  provincia, 
  localidad,
  codigo_Postal as codigo_postal,
  SAFE_CAST(ID_Direccion AS INT64) as id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_Tarjeta as tipo_tarjeta,
  cuotas,
  banco,
  subtotal_Sin_Descuento as subtotal_sin_descuento,
  subtotal_Con_Descuento as subtotal_con_descuento,
  total_Envio as total_envio, 
  total_Pagar as total_pagar,
  precio_unitario as precio_unitario,
  ID_Categoria as id_categoria,
  Categoria as categoria,
  cantidad_Producto as cantidad_producto,
  ID_Proveedor as id_proveedor,
  Proveedor as proveedor,
  SAFE_CAST(ID_Transportista AS INT64) as id_transportista,
  ID_Producto AS id_producto,
  nombre_Producto,
  sku_Producto,
  SAFE_CAST(ID_Estado AS INT64) as id_estado,
  estado,
  ultima_Actualizacion as ultima_actualizacion,
  PARTITIONDATE as partition_date
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE PARTITIONDATE = v_ultima_partition
GROUP BY ALL
)

SELECT
  partition_date,
  fecha_creacion,
  id_transaccion,
  STRING_AGG(DISTINCT id_detalle_transaccion, ' | ') as id_detalle_transaccion,
  id_estado,
  estado,
  ultima_actualizacion,

  -- FLAG VENTA BRUTA
  CASE WHEN estado IN (
    'Pago aceptado', 
    'A facturar', 
    'Facturado', 
    'Preparación en curso', 
    'Preparación en proceso', 
    'Enviado', 
    'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 
    'Parcialmente Entregada', 
    'Entrega Fallida', 
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_bruta,

  -- FLAG VENTA CONCILIADA
  CASE WHEN estado IN (
    'Pago aceptado', 
    'A facturar', 
    'Facturado', 
    'Preparación en curso', 
    'Preparación en proceso', 
    'Enviado', 
    'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 
    'Parcialmente Entregada', 
    'Entrega Fallida', 
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_conciliada,

  -- FLAG VENTA NETA
  CASE 
  WHEN estado = 'Entregado' THEN TRUE
  ELSE FALSE
  END AS flag_venta_neta,

  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  CASE 
  WHEN genero = 'Sr.' THEN 'M'
  WHEN genero = 'Sra.' THEN 'F'
  END AS genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario,
  STRING_AGG(DISTINCT id_categoria, ' | ') as id_categoria,
  STRING_AGG(DISTINCT categoria, ' | ') as categoria,
  STRING_AGG(DISTINCT cantidad_producto, ' | ') as cantidad_producto,
  id_proveedor,
  proveedor,
  id_transportista,
  STRING_AGG(DISTINCT id_producto, ' | ') as id_productos,
  STRING_AGG(DISTINCT nombre_Producto, ' | ') as productos,
  STRING_AGG(DISTINCT sku_Producto, ' | ') as sku_productos
FROM ultima_particion
WHERE LOWER(nombre_Producto) NOT LIKE 'producto de prueba%'
--AND (categoria IS NULL OR TRIM(categoria) = '')
--AND (proveedor IS NULL OR TRIM(proveedor) = '')
--AND (nro_documento IS NULL OR TRIM(nro_documento) = '')
--AND (genero IS NULL OR TRIM(genero) = '')
GROUP BY 
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_estado,
  estado,
  id_proveedor,
  proveedor,
  id_transportista,
  ultima_actualizacion,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario
ORDER BY fecha_creacion DESC, id_transaccion DESC, ultima_actualizacion DESC;


-------------------------------------------------------------------------------
-- Ordenes historicas para cierre de mes contra REPORTE APER --
-------------------------------------------------------------------------------

WITH base_orders AS (
  SELECT
    DATE(fecha_Creacion) as fecha_creacion,
    SAFE_CAST(Id_Transaccion AS INT64) as id_transaccion,
    ID_Detalle_Transaccion as id_detalle_transaccion,
    SAFE_CAST(ID_Carrito AS INT64) as id_carrito,
    SAFE_CAST(ID_Cliente AS INT64) as id_cliente,
    nombre,
    apellido,
    genero,
    tipo_de_Documento as tipo_de_documento,
    nro_Documento as nro_documento,
    segmento,
    email,
    tel_Contacto as telefono,
    provincia,
    localidad,
    codigo_Postal as codigo_postal,
    SAFE_CAST(ID_Direccion AS INT64) as id_direccion,
    envio,
    pago_combinado,
    medio_de_pago,
    bin,
    tipo_Tarjeta as tipo_tarjeta,
    cuotas,
    banco,
    SAFE_CAST(subtotal_Sin_Descuento AS NUMERIC) as subtotal_sin_descuento,
    SAFE_CAST(subtotal_Con_Descuento AS NUMERIC) as subtotal_con_descuento,
    SAFE_CAST(total_Envio AS NUMERIC) as total_envio,
    SAFE_CAST(total_Pagar AS NUMERIC) as total_pagar,
    SAFE_CAST(precio_unitario AS NUMERIC) as precio_unitario,
    ID_Categoria as id_categoria,
    Categoria as categoria,
    SAFE_CAST(cantidad_Producto AS NUMERIC) as cantidad_producto,
    ID_Proveedor as id_proveedor,
    Proveedor as proveedor,
    SAFE_CAST(ID_Transportista AS INT64) as id_transportista,
    ID_Producto as id_producto,
    nombre_Producto as nombre_producto,
    sku_Producto as sku_producto,
    ultima_Actualizacion as ultima_actualizacion,
    SAFE_CAST(ID_Estado AS INT64) as id_estado,
    estado,
    motivo_error as tipo_error,
    PARTITIONDATE as partition_date,
    ROW_NUMBER() OVER (
      PARTITION BY SAFE_CAST(Id_Transaccion AS INT64), ID_Detalle_Transaccion, estado, ultima_Actualizacion
      ORDER BY PARTITIONDATE ASC
    ) as rn
  FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
),

dedup_partitions AS (
  -- Colapsa duplicados de partición (mismo estado/fecha ingerido en distintas cargas)
  SELECT *
  FROM base_orders
  WHERE rn = 1
),

estado_al_cierre AS (
  -- Grano = ítem (id_detalle_transaccion). De todos los cambios de estado
  -- ocurridos hasta la fecha de cierre, se queda con el más reciente por ítem
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY id_detalle_transaccion
      ORDER BY ultima_actualizacion DESC, partition_date DESC
    ) as rn_cierre
  FROM dedup_partitions
  WHERE DATE(fecha_creacion) BETWEEN '2026-05-01' AND '2026-05-31'
    AND DATE(ultima_actualizacion) <= '2026-06-03'
)

SELECT
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_detalle_transaccion,
  id_estado,
  estado,
  tipo_error,
  ultima_actualizacion,

  -- FLAG VENTA BRUTA
  CASE WHEN estado IN (
    'Pago aceptado',
    'A facturar',
    'Facturado',
    'Preparación en curso',
    'Preparación en proceso',
    'Enviado',
    'Listo para retiro en tienda',
    'Producto Disponible para Retirar en Tienda',
    'Parcialmente Entregada',
    'Entrega Fallida',
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_bruta,

  -- FLAG VENTA CONCILIADA
  CASE WHEN estado IN (
    'Pago aceptado',
    'A facturar',
    'Facturado',
    'Preparación en curso',
    'Preparación en proceso',
    'Enviado',
    'Listo para retiro en tienda',
    'Producto Disponible para Retirar en Tienda',
    'Parcialmente Entregada',
    'Entrega Fallida',
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_conciliada,

  -- FLAG VENTA NETA
  CASE
    WHEN estado = 'Entregado' THEN TRUE
    ELSE FALSE
  END AS flag_venta_neta,

  id_cliente,
  id_carrito,
  nombre,
  apellido,
  CASE
    WHEN genero = 'Sr.' THEN 'M'
    WHEN genero = 'Sra.' THEN 'F'
  END AS genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia,
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  precio_unitario,
  total_envio,
  total_pagar,
  id_categoria,
  categoria,
  cantidad_producto,
  id_proveedor,
  proveedor,
  id_transportista,
  id_producto,
  nombre_producto,
  sku_producto
FROM estado_al_cierre
WHERE rn_cierre = 1
  AND LOWER(nombre_producto) NOT LIKE 'producto de prueba%'
ORDER BY id_transaccion ASC, id_detalle_transaccion ASC;


-----------------------------------------------------------------------------------------------------------
-- Ultima ingesta de las ordenes con flags de venta bruta, conciliada y neta (SIN AGG PARA LOOKER STUDIO)--
-----------------------------------------------------------------------------------------------------------

WITH ultima_particion AS (
SELECT
  DATE(fecha_Creacion) as fecha_creacion,
  SAFE_CAST(Id_Transaccion AS INT64) as id_transaccion,
  ID_Detalle_Transaccion as id_detalle_transaccion,
  SAFE_CAST(ID_Carrito AS INT64) as id_carrito, 
  SAFE_CAST(ID_Cliente AS INT64) as id_cliente, 
  nombre, 
  apellido, 
  genero, 
  tipo_de_Documento as tipo_de_documento,
  nro_Documento as nro_documento,
  segmento,
  email,
  tel_Contacto as telefono,
  provincia, 
  localidad,
  codigo_Postal as codigo_postal,
  SAFE_CAST(ID_Direccion AS INT64) as id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_Tarjeta as tipo_tarjeta,
  cuotas,
  banco,
  SAFE_CAST(subtotal_Sin_Descuento AS NUMERIC) as subtotal_sin_descuento,
  SAFE_CAST(subtotal_Con_Descuento AS NUMERIC) as subtotal_con_descuento,
  SAFE_CAST(total_Envio AS NUMERIC) as total_envio,
  SAFE_CAST(total_Pagar AS NUMERIC) as total_pagar,
  SAFE_CAST(precio_unitario AS NUMERIC) as precio_unitario,
  ID_Categoria as id_categoria,
  Categoria as categoria,
  SAFE_CAST(cantidad_Producto AS NUMERIC) as cantidad_producto,
  ID_Proveedor as id_proveedor,
  Proveedor as proveedor,
  SAFE_CAST(ID_Transportista AS INT64) as id_transportista,
  ID_Producto AS id_producto,
  nombre_Producto AS nombre_producto,
  sku_Producto as sku_producto,
  SAFE_CAST(ID_Estado AS INT64) as id_estado,
  estado,
  ultima_Actualizacion as ultima_actualizacion,
  PARTITIONDATE as partition_date
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE PARTITIONDATE = (SELECT MAX(PARTITIONDATE) FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`)
GROUP BY ALL
)

SELECT
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_detalle_transaccion,
  id_estado,
  estado,
  ultima_actualizacion,

  -- FLAG VENTA BRUTA
  CASE WHEN estado IN (
    'Pago aceptado', 
    'A facturar', 
    'Facturado', 
    'Preparación en curso', 
    'Preparación en proceso', 
    'Enviado', 
    'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 
    'Parcialmente Entregada', 
    'Entrega Fallida', 
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_bruta,

  -- FLAG VENTA CONCILIADA
  CASE WHEN estado IN (
    'Pago aceptado', 
    'A facturar', 
    'Facturado', 
    'Preparación en curso', 
    'Preparación en proceso', 
    'Enviado', 
    'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 
    'Parcialmente Entregada', 
    'Entrega Fallida', 
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_conciliada,

  -- FLAG VENTA NETA
  CASE 
  WHEN estado = 'Entregado' THEN TRUE
  ELSE FALSE
  END AS flag_venta_neta,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  CASE 
  WHEN genero = 'Sr.' THEN 'M'
  WHEN genero = 'Sra.' THEN 'F'
  END AS genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario,
  id_categoria,
  categoria,
  cantidad_producto,
  id_proveedor,
  proveedor,
  id_transportista,
  id_producto,
  nombre_producto,
  sku_producto
FROM ultima_particion
WHERE LOWER(nombre_Producto) NOT LIKE 'producto de prueba%'
GROUP BY 
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_detalle_transaccion,
  id_estado,
  id_categoria,
  categoria,
  cantidad_producto,
  estado,
  id_proveedor,
  id_producto,
  nombre_producto,
  proveedor,
  sku_producto,
  id_transportista,
  ultima_actualizacion,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario
ORDER BY fecha_creacion DESC, id_transaccion DESC, ultima_actualizacion DESC;






---------------------------------------------
--Cruce con clientes de parque con segmento--
---------------------------------------------

WITH ordenes AS (
SELECT
  fecha_Creacion as fecha_creacion,
  SAFE_CAST(Id_Transaccion AS INT64) as id_transaccion,
  ID_Detalle_Transaccion as id_detalle_transaccion,
  SAFE_CAST(ID_Carrito AS INT64) as id_carrito, 
  SAFE_CAST(ID_Cliente AS INT64) as id_cliente, 
  nombre, 
  apellido, 
  genero,
  tipo_de_Documento as tipo_de_documento,
  nro_Documento as dni,
  email,
  tel_Contacto as telefono,
  provincia, 
  localidad,
  codigo_Postal as codigo_postal,
  SAFE_CAST(ID_Direccion AS INT64) as id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_Tarjeta as tipo_tarjeta,
  cuotas,
  banco,
  subtotal_Sin_Descuento as subtotal_sin_descuento,
  subtotal_Con_Descuento as subtotal_con_descuento,
  total_Envio as total_envio, 
  total_Pagar as total_pagar,
  precio_unitario as precio_unitario,
  ID_Categoria as id_categoria,
  Categoria as categoria,
  cantidad_Producto as cantidad_producto,
  ID_Proveedor as id_proveedor,
  Proveedor as proveedor,
  SAFE_CAST(ID_Transportista AS INT64) as id_transportista,
  ID_Producto AS id_producto,
  nombre_Producto,
  sku_Producto,
  SAFE_CAST(ID_Estado AS INT64) as id_estado,
  estado,
  ultima_Actualizacion as ultima_actualizacion,
  PARTITIONDATE as partition_date
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE PARTITIONDATE = (SELECT MAX(PARTITIONDATE) FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`)
GROUP BY ALL
),

crm as (
SELECT 
  persona_documento_numero as dni, 
  segmento as segmento_crm
FROM `teco-prod-edw-5e1b.ue4_ppay_pub.ft_convergencia_vw`  
)

SELECT
  u.partition_date,
  u.fecha_creacion,
  u.id_transaccion,
  STRING_AGG(DISTINCT u.id_detalle_transaccion, ' | ') as id_detalle_transaccion,
  u.id_estado,
  u.estado,
  u.ultima_actualizacion,

  CASE WHEN u.estado IN (
    'Pago aceptado','A facturar','Facturado','Preparación en curso',
    'Preparación en proceso','Enviado','Listo para retiro en tienda',
    'Producto Disponible para Retirar en Tienda','Parcialmente Entregada',
    'Entrega Fallida','Entregado') THEN TRUE ELSE FALSE END AS flag_venta_conciliada,

  -- DATOS CLIENTE
  u.id_cliente,
  u.id_carrito,
  u.nombre, 
  u.apellido, 
  CASE 
    WHEN u.genero = 'Sr.' THEN 'M'
    WHEN u.genero = 'Sra.' THEN 'F'
  END AS genero,
  u.tipo_de_documento,
  u.dni,
  STRING_AGG(DISTINCT c.segmento_crm, ' | ') as segmento_crm,
  u.email,
  u.telefono,
  u.provincia, 
  u.localidad,
  u.codigo_postal,
  u.id_direccion,
  u.envio,
  u.pago_combinado,
  u.medio_de_pago,
  u.bin,
  u.tipo_tarjeta,
  u.cuotas,
  u.banco,
  u.subtotal_sin_descuento,
  u.subtotal_con_descuento,
  u.total_envio, 
  u.total_pagar,
  u.precio_unitario,
  STRING_AGG(DISTINCT u.id_categoria, ' | ') as id_categoria,
  STRING_AGG(DISTINCT u.categoria, ' | ') as categoria,
  STRING_AGG(DISTINCT u.cantidad_producto, ' | ') as cantidad_producto,

  u.id_proveedor,
  u.proveedor,
  u.id_transportista,

  STRING_AGG(DISTINCT u.id_producto, ' | ') as id_productos,
  STRING_AGG(DISTINCT u.nombre_Producto, ' | ') as productos,
  STRING_AGG(DISTINCT u.sku_Producto, ' | ') as sku_productos

FROM ordenes u
LEFT JOIN crm c 
  ON u.dni = c.dni

WHERE LOWER(u.nombre_Producto) NOT LIKE 'producto de prueba%'

GROUP BY 
  u.partition_date,
  u.fecha_creacion,
  u.id_transaccion,
  u.id_estado,
  u.estado,
  u.id_proveedor,
  u.proveedor,
  u.id_transportista,
  u.ultima_actualizacion,
  u.id_cliente,
  u.id_carrito,
  u.nombre, 
  u.apellido, 
  u.genero,
  u.tipo_de_documento,
  u.dni,
  u.email,
  u.telefono,
  u.provincia, 
  u.localidad,
  u.codigo_postal,
  u.id_direccion,
  u.envio,
  u.pago_combinado,
  u.medio_de_pago,
  u.bin,
  u.tipo_tarjeta,
  u.cuotas,
  u.banco,
  u.subtotal_sin_descuento,
  u.subtotal_con_descuento,
  u.total_envio, 
  u.total_pagar,
  u.precio_unitario
ORDER BY u.fecha_creacion DESC, u.id_transaccion DESC, u.ultima_actualizacion DESC;



-----------------------------------------------------------------------------------------
-- CHECK HISTORICO POR TRX
-----------------------------------------------------------------------------------------
SELECT 
PARTITIONDATE,
fecha_Creacion,
Id_Transaccion,
ID_Detalle_Transaccion,
estado,
ultima_Actualizacion,
ID_Cliente,
nombre, 
apellido,
nombre_Producto
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE Id_Transaccion = '366'
ORDER BY PARTITIONDATE ASC, ultima_Actualizacion asc





-----------------------------------------------------------------------------------------
-- CHECK DUPLICADOS
-----------------------------------------------------------------------------------------

SELECT DISTINCT
PARTITIONDATE, -- aca iria particionDate
COUNT(*) AS registros, -- CONTEO REGISTROS
COUNT(DISTINCT Id_Transaccion) AS Id_Transaccion, -- CONTEO ORDENES
IF(COUNT(*) > COUNT(DISTINCT Id_Transaccion), TRUE, FALSE) AS flag_duplicados
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE partitionDate BETWEEN '2025-12-22' AND '2026-02-23'
GROUP BY ALL
ORDER BY flag_duplicados DESC




-----------------------------------------------------------------------------------------
-- CREACION DE TABLA ORDENES EN BQ
-----------------------------------------------------------------------------------------



-- Paso 1: Borrar todo el contenido de la tabla
TRUNCATE TABLE `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`;

-- Paso 2: Insertar los datos frescos
INSERT INTO `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`

WITH ultima_particion AS (
SELECT
  DATE(fecha_Creacion) as fecha_creacion,
  SAFE_CAST(Id_Transaccion AS INT64) as id_transaccion,
  ID_Detalle_Transaccion as id_detalle_transaccion,
  SAFE_CAST(ID_Carrito AS INT64) as id_carrito, 
  SAFE_CAST(ID_Cliente AS INT64) as id_cliente, 
  nombre, 
  apellido, 
  genero, 
  tipo_de_Documento as tipo_de_documento,
  nro_Documento as nro_documento,
  segmento,
  email,
  tel_Contacto as telefono,
  provincia, 
  localidad,
  codigo_Postal as codigo_postal,
  SAFE_CAST(ID_Direccion AS INT64) as id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_Tarjeta as tipo_tarjeta,
  cuotas,
  banco,
  SAFE_CAST(subtotal_Sin_Descuento AS NUMERIC) as subtotal_sin_descuento,
  SAFE_CAST(subtotal_Con_Descuento AS NUMERIC) as subtotal_con_descuento,
  SAFE_CAST(total_Envio AS NUMERIC) as total_envio,
  SAFE_CAST(total_Pagar AS NUMERIC) as total_pagar,
  SAFE_CAST(precio_unitario AS NUMERIC) as precio_unitario,
  ID_Categoria as id_categoria,
  Categoria as categoria,
  SAFE_CAST(cantidad_Producto AS NUMERIC) as cantidad_producto,
  ID_Proveedor as id_proveedor,
  Proveedor as proveedor,
  SAFE_CAST(ID_Transportista AS INT64) as id_transportista,
  ID_Producto AS id_producto,
  nombre_Producto AS nombre_producto,
  sku_Producto as sku_producto,
  SAFE_CAST(ID_Estado AS INT64) as id_estado,
  estado,
  ultima_Actualizacion as ultima_actualizacion,
  PARTITIONDATE as partition_date
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE PARTITIONDATE = (SELECT MAX(PARTITIONDATE) FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`)
GROUP BY ALL
)

SELECT
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_detalle_transaccion,
  id_estado,
  estado,
  ultima_actualizacion,

  -- FLAG VENTA BRUTA
  CASE WHEN estado IN (
    'Pago aceptado', 
    'A facturar', 
    'Facturado', 
    'Preparación en curso', 
    'Preparación en proceso', 
    'Enviado', 
    'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 
    'Parcialmente Entregada', 
    'Entrega Fallida', 
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_bruta,

  -- FLAG VENTA CONCILIADA
  CASE WHEN estado IN (
    'Pago aceptado', 
    'A facturar', 
    'Facturado', 
    'Preparación en curso', 
    'Preparación en proceso', 
    'Enviado', 
    'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 
    'Parcialmente Entregada', 
    'Entrega Fallida', 
    'Entregado') THEN TRUE
  ELSE FALSE
  END AS flag_venta_conciliada,

  -- FLAG VENTA NETA
  CASE 
  WHEN estado = 'Entregado' THEN TRUE
  ELSE FALSE
  END AS flag_venta_neta,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  CASE 
  WHEN genero = 'Sr.' THEN 'M'
  WHEN genero = 'Sra.' THEN 'F'
  END AS genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario,
  id_categoria,
  categoria,
  cantidad_producto,
  id_proveedor,
  proveedor,
  id_transportista,
  id_producto,
  nombre_producto,
  sku_producto
FROM ultima_particion
WHERE LOWER(nombre_Producto) NOT LIKE 'producto de prueba%'
GROUP BY 
  partition_date,
  fecha_creacion,
  id_transaccion,
  id_detalle_transaccion,
  id_estado,
  id_categoria,
  categoria,
  cantidad_producto,
  estado,
  id_proveedor,
  id_producto,
  nombre_producto,
  proveedor,
  sku_producto,
  id_transportista,
  ultima_actualizacion,
  id_cliente,
  id_carrito,
  nombre, 
  apellido, 
  genero,
  tipo_de_documento,
  nro_documento,
  segmento,
  email,
  telefono,
  provincia, 
  localidad,
  codigo_postal,
  id_direccion,
  envio,
  pago_combinado,
  medio_de_pago,
  bin,
  tipo_tarjeta,
  cuotas,
  banco,
  subtotal_sin_descuento,
  subtotal_con_descuento,
  total_envio, 
  total_pagar,
  precio_unitario
ORDER BY fecha_creacion DESC, id_transaccion DESC, ultima_actualizacion DESC;






-----------------------------------------------------------------------------------------
-- CREACION DE TABLA DETALLE ORDENES EN BQ
-----------------------------------------------------------------------------------------

DECLARE v_fecha_inicio STRING DEFAULT '20251222'; 
DECLARE v_fecha_fin STRING DEFAULT '20260525'; 

CREATE OR REPLACE TABLE `telecom-bq.TEMP_Bauti_e4.Mrktp_Detalle_Ordenes` AS (

WITH 
crm_orders AS (
  SELECT
    DATE(PARTITIONDATE) AS partition_date,
    DATE(fecha_Creacion) AS fecha,
    SAFE_CAST(Id_Transaccion AS INT64) AS transaction_id,
    medio_de_pago,
    tipo_Tarjeta AS tipo_tarjeta,
    cuotas,
    Categoria AS categoria,
    ID_Producto AS id_producto, 
    nombre_Producto AS nombre_producto,
    SAFE_CAST(total_Pagar AS NUMERIC) AS purchase_revenue,
    SAFE_CAST(cantidad_Producto AS NUMERIC) AS productos_vendidos
  FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
  WHERE estado IN (
    'Pago aceptado', 'A facturar', 'Facturado', 'Preparación en curso', 
    'Preparación en proceso', 'Enviado', 'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 'Parcialmente Entregada', 
    'Entrega Fallida', 'Entregado'
  )
  -- Traemos SOLO la última foto que tiene el panorama completo e histórico del CRM
  AND DATE(PARTITIONDATE) = CURRENT_DATE()
  GROUP BY ALL
),

ga4_orders AS (
  SELECT
    DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
    SAFE_CAST(ecommerce.transaction_id AS INT64) AS transaction_id,
    items.item_id,
    items.item_name,
    items.item_category2,
    items.item_category3
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  LEFT JOIN UNNEST(items) AS items
  -- GA4 sí necesita recorrer todo el rango para poder aportarle las categorías al histórico del CRM
  WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
    AND device.web_info.hostname = 'market.personal.com.ar'
    AND event_name = 'purchase'
    AND ecommerce.transaction_id IS NOT NULL
  GROUP BY ALL
),

match_orders AS (
  SELECT
    a.partition_date,
    a.fecha,
    a.transaction_id,
    a.id_producto,
    a.nombre_producto,
    a.medio_de_pago,
    a.tipo_tarjeta,
    a.cuotas,
    a.purchase_revenue,
    a.productos_vendidos,
    COALESCE(b.item_category2, a.categoria) AS categoria,
    b.item_category3 AS subcategoria
  FROM crm_orders AS a
  LEFT JOIN ga4_orders AS b
    ON  a.transaction_id = b.transaction_id
    AND a.id_producto = b.item_id
)

SELECT 
  partition_date,
  fecha,
  transaction_id,
  id_producto,
  nombre_producto,
  medio_de_pago,
  tipo_tarjeta,
  cuotas,
  purchase_revenue,
  productos_vendidos,
  categoria,
  subcategoria
FROM match_orders
);


-----------------------------------------------------------------------------------------
-- ACTUALIZACION DE LA TABLA DETALLE ORDENES EN BQ
-----------------------------------------------------------------------------------------
-- 1. Definimos el día vencido (Ayer) en los dos formatos que necesitamos
DECLARE v_fecha_ayer_ga4 STRING DEFAULT REPLACE(CAST(CURRENT_DATE() - 1 AS STRING), "-", ""); 
DECLARE v_fecha_ayer_crm DATE DEFAULT CURRENT_DATE() - 1;

-- 2. Borramos de tu tabla destino la partición de ayer para dejar el espacio limpio.
DELETE FROM `telecom-bq.TEMP_Bauti_e4.Mrktp_Detalle_Ordenes`
WHERE partition_date = v_fecha_ayer_crm; 

-- 3. INSERCIÓN DE LA INFORMACIÓN ACTUALIZADA
INSERT INTO `telecom-bq.TEMP_Bauti_e4.Mrktp_Detalle_Ordenes`
WITH 
crm_orders AS (
  SELECT
    DATE(PARTITIONDATE) AS partition_date,
    DATE(fecha_Creacion) AS fecha,
    SAFE_CAST(Id_Transaccion AS INT64) AS transaction_id,
    medio_de_pago,
    tipo_Tarjeta AS tipo_tarjeta,
    cuotas,
    Categoria AS categoria,
    ID_Producto AS id_producto, 
    nombre_Producto AS nombre_producto,
    SAFE_CAST(total_Pagar AS NUMERIC) AS purchase_revenue,
    SAFE_CAST(cantidad_Producto AS NUMERIC) AS productos_vendidos
  FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
  WHERE estado IN (
    'Pago aceptado', 'A facturar', 'Facturado', 'Preparación en curso', 
    'Preparación en proceso', 'Enviado', 'Listo para retiro en tienda', 
    'Producto Disponible para Retirar en Tienda', 'Parcialmente Entregada', 
    'Entrega Fallida', 'Entregado')
  AND DATE(PARTITIONDATE) = CURRENT_DATE()
  GROUP BY ALL
),

ga4_orders AS (
  SELECT
    DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
    SAFE_CAST(ecommerce.transaction_id AS INT64) AS transaction_id,
    items.item_id,
    items.item_name,
    items.item_category2,
    items.item_category3
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  LEFT JOIN UNNEST(items) AS items
  WHERE _TABLE_SUFFIX = v_fecha_ayer_ga4
    AND device.web_info.hostname = 'market.personal.com.ar'
    AND event_name = 'purchase'
    AND ecommerce.transaction_id IS NOT NULL
  GROUP BY ALL
),

match_orders AS (
  SELECT
    a.partition_date,
    a.fecha,
    a.transaction_id,
    a.id_producto,
    a.nombre_producto,
    a.medio_de_pago,
    a.tipo_tarjeta,
    a.cuotas,
    a.purchase_revenue,
    a.productos_vendidos,
    COALESCE(b.item_category2, a.categoria) AS categoria,
    b.item_category3 AS subcategoria
  FROM crm_orders AS a
  LEFT JOIN ga4_orders AS b
    ON  a.transaction_id = b.transaction_id
    AND a.id_producto = b.item_id
)

SELECT 
  partition_date,
  fecha,
  transaction_id,
  id_producto,
  nombre_producto,
  medio_de_pago,
  tipo_tarjeta,
  cuotas,
  purchase_revenue,
  productos_vendidos,
  categoria,
  subcategoria
FROM match_orders;




-----------------------------------------------------------------------------------------
-- CRUCE DE VENTAS CRM CONTRA TIENDA POR DNI
-----------------------------------------------------------------------------------------


with 
tienda as (
SELECT DISTINCT
a.Fecha_pedido AS Fecha,
SAFE_CAST((documento_nro) AS INT64) AS DNI,
tel_contacto AS Linea,
b.producto
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_purchase` a
INNER JOIN (SELECT DISTINCT purchase_sk, numero_de_pedido, tracking_status, tipo_de_producto as producto
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.vw_ft_orden_digital_purchase`
WHERE numero_de_pedido IS NOT NULL) b
ON a.purchase_sk = b.purchase_sk
WHERE DATE(src_partitionDate, 'America/Argentina/Buenos_Aires') BETWEEN '2026-05-10' AND '2026-05-18'
AND Fecha_pedido BETWEEN '2026-05-11' AND '2026-05-18'
AND (UPPER(a.Product_Number) LIKE '%FAN_PRD_AM%'
OR UPPER(a.Product_Number) LIKE '%FAN_PRD_EM%')
AND b.numero_de_pedido IS NOT NULL
GROUP BY ALL
),

market as (
select distinct
SAFE_CAST((nro_documento) AS INT64) AS dni 
from `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
where fecha_creacion between '2026-05-11' and '2026-05-18'
and flag_venta_conciliada is true
)

select 
a.DNI,
b.dni
from tienda a 
INNER JOIN market b
ON a.DNI = b.dni








----------------------------
ATRIBUCION DE CRM
----------------------------

#ATRIBUCION

--CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes_Atribucion_Usuarios AS ( 

TRUNCATE TABLE `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes_Atribucion_Usuarios`;

INSERT INTO `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes_Atribucion_Usuarios`

WITH
base_ga4 AS (
  SELECT DISTINCT
    DATE(fecha) AS fecha,
    user_pseudo_id AS user_id,
    session_id,
    id_cliente,
    SAFE_CAST(transaction_id AS INT64) AS transaction_id,
    session_source AS fuente,
    session_medium AS medio,
    session_campaign AS campania
  FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Items_GA4`
),

usuarios AS (
  SELECT DISTINCT
    fecha,
    user_id,
    fuente,
    medio,
    campania
  FROM base_ga4
),

sesiones AS (
  SELECT DISTINCT
    fecha,
    session_id,
    fuente,
    medio,
    campania
  FROM base_ga4
),

ga4_por_transaccion AS (
  SELECT
    transaction_id,
    id_cliente,
    fuente,
    medio,
    campania,
    ROW_NUMBER() OVER (PARTITION BY transaction_id ORDER BY fecha ASC) AS rn
  FROM base_ga4
  WHERE transaction_id IS NOT NULL
),

ga4_por_cliente AS (
  SELECT
    id_cliente,
    fuente,
    medio,
    campania,
    ROW_NUMBER() OVER (PARTITION BY id_cliente ORDER BY fecha DESC) AS rn
  FROM base_ga4
  WHERE id_cliente IS NOT NULL
),

ordenes AS (
  SELECT
    DATE(fecha_creacion) AS fecha,
    id_transaccion AS transaction_id,
    id_cliente,
    SUM(cantidad_producto) AS productos_vendidos,
    SUM(total_pagar) AS revenue
  FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
  WHERE flag_venta_conciliada IS TRUE
  GROUP BY 1, 2, 3
),

ventas AS (
  SELECT
    o.fecha,
    o.transaction_id,
    o.id_cliente,
    o.productos_vendidos,
    o.revenue,
    COALESCE(gt.fuente, gc.fuente) AS fuente,
    COALESCE(gt.medio, gc.medio) AS medio,
    COALESCE(gt.campania, gc.campania) AS campania
  FROM ordenes o
  LEFT JOIN ga4_por_transaccion gt
    ON o.transaction_id = gt.transaction_id AND gt.rn = 1
  LEFT JOIN ga4_por_cliente gc
    ON o.id_cliente = gc.id_cliente AND gc.rn = 1
)

SELECT
  u.fecha,
  u.user_id,
  CAST(NULL AS STRING) AS session_id,
  u.fuente,
  u.medio,
  u.campania,
  CAST(NULL AS INT64) AS transaction_id,
  CAST(NULL AS INT64) AS id_cliente,
  0 AS productos_vendidos,
  CAST(0 AS NUMERIC) AS revenue
FROM usuarios u

UNION ALL

SELECT
  s.fecha,
  CAST(NULL AS STRING) AS user_id,
  s.session_id,
  s.fuente,
  s.medio,
  s.campania,
  CAST(NULL AS INT64) AS transaction_id,
  CAST(NULL AS INT64) AS id_cliente,
  0 AS productos_vendidos,
  CAST(0 AS NUMERIC) AS revenue
FROM sesiones s

UNION ALL

SELECT
  v.fecha,
  CAST(NULL AS STRING) AS user_id,
  CAST(NULL AS STRING) AS session_id,
  v.fuente,
  v.medio,
  v.campania,
  v.transaction_id,
  v.id_cliente,
  v.productos_vendidos,
  v.revenue
FROM ventas v















CASE
  WHEN REGEXP_MATCH(estado, 'Pago aceptado|Preparación en curso|Enviado|Entregado')
    THEN 'Aceptado'
  WHEN REGEXP_MATCH(estado, 'Reembolsado')
    THEN 'Reembolsado'
  WHEN REGEXP_MATCH(estado, 'Cancelado')
    THEN 'Cancelado'
  WHEN REGEXP_MATCH(estado, 'Error en pago')
    THEN 'Rechazado por Gateway-Banco'
  WHEN REGEXP_MATCH(estado, 'Compra No Autorizada')
    THEN 'Rechazado por Fraude'
  ELSE estado
END