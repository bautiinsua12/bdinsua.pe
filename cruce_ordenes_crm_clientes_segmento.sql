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
    'Pago aceptado','A facturar','Facturado','Prepración en curso',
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
  u.total_pagar
ORDER BY u.fecha_creacion DESC, u.id_transaccion DESC, u.ultima_actualizacion DESC;