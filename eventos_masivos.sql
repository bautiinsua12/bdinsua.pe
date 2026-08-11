

-----------------------------------------------------------------------------------------
-- ACUMULADO HOT SALE 2026
-----------------------------------------------------------------------------------------

#RESUMEN HOTSALE2026

CREATE OR REPLACE TABLE `telecom-bq.TEMP_Bauti_e4.Mrktp_Hotsale2026_Resumen`  AS (

WITH
usuarios AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS Fecha,
  user_pseudo_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260511' AND '20260518'
  AND device.web_info.hostname = 'market.personal.com.ar'
),

usuarios_sumarizado AS (
SELECT
  "Hot Sale 2026" AS Evento,
  "Usuarios" AS Metrica,
  COUNT(DISTINCT IF(Fecha = '2026-05-11', user_pseudo_id, NULL)) AS Dia_1,
  COUNT(DISTINCT IF(Fecha = '2026-05-12', user_pseudo_id, NULL)) AS Dia_2,
  COUNT(DISTINCT IF(Fecha = '2026-05-13', user_pseudo_id, NULL)) AS Dia_3,
  COUNT(DISTINCT IF(Fecha = '2026-05-14', user_pseudo_id, NULL)) AS Dia_4,
  COUNT(DISTINCT IF(Fecha = '2026-05-15', user_pseudo_id, NULL)) AS Dia_5,
  COUNT(DISTINCT IF(Fecha = '2026-05-16', user_pseudo_id, NULL)) AS Dia_6,
  COUNT(DISTINCT IF(Fecha = '2026-05-17', user_pseudo_id, NULL)) AS Dia_7,
  COUNT(DISTINCT IF(Fecha = '2026-05-18', user_pseudo_id, NULL)) AS Dia_8,
  COUNT(DISTINCT IF(Fecha BETWEEN '2026-05-11' AND '2026-05-18', user_pseudo_id, NULL)) AS Acumulado_Total
FROM usuarios
GROUP BY ALL
),

venta_conciliada AS (
  SELECT
  fecha_creacion AS Fecha,
  COUNT(DISTINCT id_transaccion)  AS Ventas,
  SUM(cantidad_producto) AS Productos_vendidos
  FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
  WHERE fecha_creacion BETWEEN '2026-05-11' AND '2026-05-18'
  AND flag_venta_conciliada IS TRUE
  GROUP BY ALL
),

ventas_c_sumarizado AS (
SELECT
  "Hot Sale 2026" AS Evento,
  "Ventas (CRM)"  AS Metrica,
  SUM(IF(Fecha = '2026-05-11', Ventas, 0)) AS Dia_1,
  SUM(IF(Fecha = '2026-05-12', Ventas, 0)) AS Dia_2,
  SUM(IF(Fecha = '2026-05-13', Ventas, 0)) AS Dia_3,
  SUM(IF(Fecha = '2026-05-14', Ventas, 0)) AS Dia_4,
  SUM(IF(Fecha = '2026-05-15', Ventas, 0)) AS Dia_5,
  SUM(IF(Fecha = '2026-05-16', Ventas, 0)) AS Dia_6,
  SUM(IF(Fecha = '2026-05-17', Ventas, 0)) AS Dia_7,
  SUM(IF(Fecha = '2026-05-18', Ventas, 0)) AS Dia_8,
  SUM(IF(Fecha BETWEEN '2026-05-11' AND '2026-05-18', Ventas, 0)) AS Acumulado_v
FROM venta_conciliada
GROUP BY ALL
),

productos_c_sumarizado AS (
SELECT
  "Hot Sale 2026" AS Evento,
  "Productos vendidos (CRM)" AS Metrica,
  SUM(IF(Fecha = '2026-05-11', Productos_vendidos, 0)) AS Dia_1,
  SUM(IF(Fecha = '2026-05-12', Productos_vendidos, 0)) AS Dia_2,
  SUM(IF(Fecha = '2026-05-13', Productos_vendidos, 0)) AS Dia_3,
  SUM(IF(Fecha = '2026-05-14', Productos_vendidos, 0)) AS Dia_4,
  SUM(IF(Fecha = '2026-05-15', Productos_vendidos, 0)) AS Dia_5,
  SUM(IF(Fecha = '2026-05-16', Productos_vendidos, 0)) AS Dia_6,
  SUM(IF(Fecha = '2026-05-17', Productos_vendidos, 0)) AS Dia_7,
  SUM(IF(Fecha = '2026-05-18', Productos_vendidos, 0)) AS Dia_8,
  SUM(IF(Fecha BETWEEN '2026-05-11' AND '2026-05-18', Productos_vendidos, 0)) AS Acumulado_pv
FROM venta_conciliada
GROUP BY ALL
),

conversion_c_sumarizada AS (
SELECT
  "Hot Sale 2026" AS Evento,
  "Conversión" AS Metrica,
  ROUND(SAFE_DIVIDE((SELECT Dia_1 FROM ventas_c_sumarizado), (SELECT Dia_1 FROM usuarios_sumarizado)) * 100, 2) AS Dia_1,
  ROUND(SAFE_DIVIDE((SELECT Dia_2 FROM ventas_c_sumarizado), (SELECT Dia_2 FROM usuarios_sumarizado)) * 100, 2) AS Dia_2,
  ROUND(SAFE_DIVIDE((SELECT Dia_3 FROM ventas_c_sumarizado), (SELECT Dia_3 FROM usuarios_sumarizado)) * 100, 2) AS Dia_3,
  ROUND(SAFE_DIVIDE((SELECT Dia_4 FROM ventas_c_sumarizado), (SELECT Dia_4 FROM usuarios_sumarizado)) * 100, 2) AS Dia_4,
  ROUND(SAFE_DIVIDE((SELECT Dia_5 FROM ventas_c_sumarizado), (SELECT Dia_5 FROM usuarios_sumarizado)) * 100, 2) AS Dia_5,
  ROUND(SAFE_DIVIDE((SELECT Dia_6 FROM ventas_c_sumarizado), (SELECT Dia_6 FROM usuarios_sumarizado)) * 100, 2) AS Dia_6,
  ROUND(SAFE_DIVIDE((SELECT Dia_7 FROM ventas_c_sumarizado), (SELECT Dia_7 FROM usuarios_sumarizado)) * 100, 2) AS Dia_7,
  ROUND(SAFE_DIVIDE((SELECT Dia_8 FROM ventas_c_sumarizado), (SELECT Dia_8 FROM usuarios_sumarizado)) * 100, 2) AS Dia_8,
  ROUND(SAFE_DIVIDE((SELECT Acumulado_v FROM ventas_c_sumarizado), (SELECT Acumulado_Total FROM usuarios_sumarizado)) * 100, 2) AS Acumulado_cr
)


SELECT * FROM usuarios_sumarizado
UNION ALL
SELECT * FROM ventas_c_sumarizado
UNION ALL
SELECT * FROM productos_c_sumarizado
UNION ALL
SELECT * FROM conversion_c_sumarizada

ORDER BY CASE 
  WHEN Metrica = 'Usuarios' THEN 1
  WHEN Metrica = 'Ventas (CRM)' THEN 2
  WHEN Metrica = 'Productos vendidos (CRM)' THEN 3
  WHEN Metrica = 'Conversión' THEN 4
END
)





-----------------------------------------------------------------------------------------
-- ATRIBUCION HOT SALE 2026
-----------------------------------------------------------------------------------------


#HOT SALE | ATRIBUCION | MARKETPLACE

CREATE OR REPLACE TABLE `telecom-bq.TEMP_Bauti_e4.Mrktp_Hotsale2026_Atribucion`  AS (

WITH 
base_sesiones AS (
SELECT *
FROM (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  COALESCE(session_traffic_source_last_click.cross_channel_campaign.campaign_name, 'no asignado') AS campania,
  COALESCE(session_traffic_source_last_click.cross_channel_campaign.medium, 'no asignado') AS medio,
  COALESCE(session_traffic_source_last_click.cross_channel_campaign.source, 'no asignado') AS fuente,
  SAFE_CAST(ecommerce.transaction_id AS INT64) AS transaction_id,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  ROW_NUMBER() OVER(PARTITION BY CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) ORDER BY event_timestamp ASC) AS rn
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260511' AND '20260518'
  AND device.web_info.hostname = 'market.personal.com.ar'
)
WHERE rn = 1
),

-- Base eventos/transacciones
base_transacciones AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  COALESCE(session_traffic_source_last_click.cross_channel_campaign.campaign_name, 'no asignado') AS campania,
  COALESCE(session_traffic_source_last_click.cross_channel_campaign.medium, 'no asignado') AS medio,
  COALESCE(session_traffic_source_last_click.cross_channel_campaign.source, 'no asignado') AS fuente,
  SAFE_CAST(ecommerce.transaction_id AS INT64) AS transaction_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260511' AND '20260518'
  AND device.web_info.hostname = 'market.personal.com.ar'
),

-- Transacciones analytics atribuidas
analytics_transacciones_atribuidas AS (
SELECT *
FROM (
SELECT DISTINCT
  transaction_id,
  campania,
  medio,
  fuente,
  ROW_NUMBER() OVER(PARTITION BY transaction_id ORDER BY fecha ASC) AS rn
FROM base_transacciones
WHERE transaction_id IS NOT NULL
)
WHERE rn = 1
),

-- Transacciones CRM
report_purchase AS (
SELECT
  fecha_creacion AS fecha,
  id_cliente,
  id_transaccion AS transaction_id,
FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
WHERE flag_venta_conciliada IS TRUE
  AND fecha_creacion BETWEEN '2026-05-11' AND '2026-05-18'
GROUP BY ALL
),

-- CRM + atribución analytics
transacciones_atribuidas AS (
SELECT
  a.fecha,
  a.transaction_id as transaction_id,
  COALESCE(b.campania, 'No asignado') AS campania,
  COALESCE(b.medio, 'No asignado') AS medio,
  COALESCE(b.fuente, 'No asignado') AS fuente
FROM report_purchase a
LEFT JOIN analytics_transacciones_atribuidas b
  ON a.transaction_id = b.transaction_id
GROUP BY ALL
),

-- Base final transacciones
transacciones_final AS (
SELECT
  fecha,
  campania,
  medio,
  fuente,
  transaction_id,
FROM transacciones_atribuidas
GROUP BY ALL
),

-- Base final sesiones
sesiones_final AS (
SELECT
  fecha,
  campania,
  medio,
  fuente,
  session_id,
  user_pseudo_id
FROM base_sesiones
GROUP BY ALL
)

-- Resultado final
SELECT
  COALESCE(a.fecha, b.fecha) AS periodo,
  COALESCE(a.campania, b.campania, 'no asignado') AS campania,
  COALESCE(a.fuente, b.fuente, 'no asignado') AS fuente,
  COALESCE(a.medio, b.medio, 'no asignado') AS medio,
  a.session_id AS sesiones,
  a.user_pseudo_id AS usuarios,
  b.transaction_id AS transaction_id,
FROM sesiones_final a
FULL JOIN transacciones_final b
  ON a.fecha = b.fecha
  AND a.medio = b.medio
  AND a.fuente = b.fuente
  AND a.campania = b.campania
ORDER BY sesiones DESC
)











-----------------------------------------------------------------------------------------
-- Ordenes con detalle de pago y de producto
-----------------------------------------------------------------------------------------



CREATE OR REPLACE TABLE `telecom-bq.TEMP_Bauti_e4.Mrktp_Hotsale2026_Detalle_producto`  AS (

WITH 
crm_orders AS (
  SELECT
    fecha_creacion AS fecha,
    id_transaccion AS transaction_id,
    medio_de_pago,
    tipo_tarjeta,
    cuotas,
    categoria,
    id_producto, 
    nombre_producto,
    total_pagar AS purchase_revenue,
    SAFE_CAST(cantidad_producto AS NUMERIC) AS productos_vendidos
  FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Ordenes`
  WHERE fecha_creacion BETWEEN '2026-05-11' AND '2026-05-18'
    AND flag_venta_conciliada IS TRUE
  GROUP BY
    fecha, transaction_id, nombre_producto, medio_de_pago,
    id_producto, tipo_tarjeta, cuotas, productos_vendidos,
    purchase_revenue, categoria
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
  WHERE _TABLE_SUFFIX BETWEEN '20260511' AND '20260518'
    AND device.web_info.hostname = 'market.personal.com.ar'
    AND event_name = 'purchase'
    AND ecommerce.transaction_id IS NOT NULL
  GROUP BY
    fecha, transaction_id, item_id, item_name, item_category2, item_category3
),

match_orders AS (
  SELECT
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
    b.item_category3 AS subcategoria,
  FROM crm_orders AS a
  LEFT JOIN ga4_orders AS b
    ON  a.transaction_id = b.transaction_id
    AND a.id_producto = b.item_id   
)

SELECT *
FROM match_orders
ORDER BY fecha DESC, transaction_id, id_producto
