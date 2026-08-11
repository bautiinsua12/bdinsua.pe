-- Cruce consolidado - Ventas Netas 

DECLARE v_fecha_inicio DATE DEFAULT '2025-07-10';
DECLARE v_fecha_fin DATE DEFAULT '2025-07-15';

WITH

REPORT_PURCHASE AS(

SELECT DISTINCT
orden,
fecha_pedido,
nombre,
apellido, 
documento_nro,
email,
tel_contacto,
doble_factor,
tipo_envio,
costo_envio, 
provincia,
localidad,
calle,
altura,
adicional_domicilio,
codigo_postal,
pago_combinado,
medio_pago,
tarjeta_tipo,
cuotas,
banco,
subtotal,
medio_pago_2,
tipo_tarjeta_2,
cuotas_2,
banco_2,
subtotal_2,
limite_compra,
cuenta_facturacion,
codigo_nmu,
product_number,
sku_name,
codigo_promocion,
promocion,
proteccion_cantidad,
proteccion_tipo,
proteccion_monto,
producto_cantidad,
producto_cantidad_total,
estado,
subestado,
ultima_actualizacion,
modelo_venta,
pago_cbs_id,
pago_cbs_id_2,
tarjeta_rechazada_nro,
CAST(cuenta_facturacion AS STRING) AS cuenta_facturacion_,
purchase_sk -- este purchase_sk surge de hacer FARM_FINGERPRINT(CONCATSUBSTR(orden,1,20),UPPER(product_number)))
FROM `teco-dev-edw-8b23.ue4_digital_pub.ft_purchase`
WHERE DATE(src_partitionDate, 'America/Argentina/Buenos_Aires') BETWEEN v_fecha_inicio AND v_fecha_fin
AND fecha_pedido BETWEEN v_fecha_inicio AND v_fecha_fin
AND UPPER(modelo_venta) = 'FULL'
AND (UPPER(product_number) LIKE '%FAN_PRD_AM%'
OR UPPER(product_number) LIKE '%FAN_PRD_EM%')
GROUP BY ALL
),


CRM AS(
SELECT DISTINCT 
DATE(fto.OrdenFechaCreacionSRC , 'America/Argentina/Buenos_Aires') AS fecha_inicio,
fto.TecoOrdenExternalId AS orden,
fto.OrdenNumero AS numero_de_pedido,
fto.OrdenEstadoNombre AS estado_pedido,
fto.OrdenEstadoProvisionamientoNombre AS fulfilment_status,
fto.OrdenEstadoTrackeoNombre AS tracking_status,
fto.OrdenNumeroComprobante AS legal_invoice_number,
cli.ClienteSegmento1Nombre AS segmento_cliente,
ftoi.ProductoTipoNombre AS tipo_de_producto,
CAST(ftoi.OrdenItemPrecioTotalUnicaVez AS INT64) AS total_pagar,
UPPER(pr.ProductoCodigo) AS product_number,
cli.ClienteSegmento1Nombre AS segmento,
FARM_FINGERPRINT(CONCAT(SUBSTR(fto.TecoOrdenExternalId,1,20),UPPER(pr.ProductoCodigo))) AS purchase_sk,
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_orden` fto
INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_orden_item` ftoi 
ON fto.OrdenSK = ftoi.OrdenSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_orden_ajuste_medio_pago` mp 
ON fto.OrdenSK = mp.OrdenSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_producto` pr 
ON ftoi.ProductoSK = pr.ProductoSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta` cn 
ON fto.CuentaSK = cn.CuentaSK
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente` cli 
ON cn.ClienteSK = cli.ClienteSK
WHERE (DATE(fto.OrdenFechaCreacionSRC , 'America/Argentina/Buenos_Aires')) BETWEEN v_fecha_inicio AND v_fecha_fin
AND UPPER(fto.OrdenEstadoTrackeoNombre) <> 'CANCELADA - PROCESO MASIVO'
AND UPPER(fto.OrdenTipoGestionNombre) <> 'CAMBIO EN GARANTIA'
AND UPPER(fto.OrdenCanalOrigenNombre) = 'E-COMMERCE'
AND UPPER(fto.OrdenEstadoNombre) IN('INICIADA', 'ACTIVADA', 'CANCELADA')
AND UPPER(fto.OrdenEstadoProvisionamientoNombre) IN('ACTIVADA', 'EN PROGRESO', 'REEMPLAZADA')
AND UPPER(ftoi.ProductoTipoNombre) IN ('DISPOSITIVO','ACCESORIO')
AND UPPER(pr.ProductoFamiliaNombre) = 'MOVIL'
AND mp.MedioPagoSRCId IS NOT NULL
AND fto.OrdenReemplazadaSRCId = '-1'
AND fto.TecoOrdenExternalId <> '-1'
AND fto.TecoOrdenExternalId IS NOT NULL
GROUP BY ALL
)

SELECT DISTINCT 
a.fecha_pedido,
COUNT(DISTINCT(a.orden)) AS ventas
FROM REPORT_PURCHASE a
LEFT OUTER JOIN CRM b 
ON a.purchase_sk = b.purchase_sk
WHERE b.numero_de_pedido IS NOT NULL -- Acá filtramos VENTAS NETAS. Si quitamos este filtro, tomamos TODAS las ordenes de PURCHASE

GROUP BY ALL ORDER BY 1