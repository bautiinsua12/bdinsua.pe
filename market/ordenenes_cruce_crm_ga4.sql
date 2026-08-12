FECHA SALIDA DE MRKTPLACE 22 DE DICIEMBRE 2025


-- CHECK ORDENES CRM vs GA4

WITH ranked_orders AS (
SELECT
  fecha_Creacion AS fecha_creacion,
  SAFE_CAST(Id_Transaccion AS INT64) AS id_transaccion,
  SAFE_CAST(ID_Cliente AS INT64) AS id_cliente,
  SAFE_CAST(ID_Estado AS INT64) AS id_estado,
  estado,
  ultima_Actualizacion AS ultima_actualizacion,
  ROW_NUMBER() OVER (PARTITION BY SAFE_CAST(Id_Transaccion AS INT64) ORDER BY ultima_Actualizacion ASC) AS rn
FROM `teco-prod-datalake-8f6a.vw_canalesdigitales_mktplace.orders`
WHERE DATE(fecha_creacion) BETWEEN '2026-02-01' AND '2026-02-17'
  AND estado IN ('Pago aceptado', 'Preparación en curso')
),

crm_orders AS (
SELECT
  fecha_creacion,
  id_transaccion,
  id_cliente
FROM ranked_orders
WHERE rn = 1
),

ga4_orders AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha_evento,
  SAFE_CAST(ecommerce.transaction_id AS INT64) AS id_transaccion,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS INT64) AS id_cliente
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260201' AND '20260217'
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
)

SELECT
  c.fecha_creacion,
  c.id_transaccion AS trx_crm,
  c.id_cliente AS id_cliente_crm,
  g.id_transaccion AS trx_ga4,
  g.id_cliente AS id_cliente_ga4,
  CASE 
  WHEN c.id_transaccion IS NOT NULL AND g.id_transaccion IS NOT NULL THEN 'Ambas'
  WHEN c.id_transaccion IS NOT NULL AND g.id_transaccion IS NULL THEN 'Solo CRM'
  WHEN c.id_transaccion IS NULL AND g.id_transaccion IS NOT NULL THEN 'Solo GA4'
  END AS validacion
FROM crm_orders c
FULL OUTER JOIN ga4_orders g
  ON c.id_transaccion = g.id_transaccion
ORDER BY c.fecha_creacion DESC, COALESCE(c.id_transaccion, g.id_transaccion) DESC




-- ORDENES GA4

SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  SAFE_CAST(ecommerce.transaction_id AS INT64) AS trx_ga,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260101' AND '20260131'
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
  ORDER BY fecha_y_hora_del_evento desc




  -- NAVEGACION GA4
DECLARE v_fecha_inicio STRING DEFAULT '20260101'; 
DECLARE v_fecha_fin STRING DEFAULT '20260131';
  

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  event_name,
  COUNT(*) AS event_count,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
  AND SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) = 206
GROUP BY 
  fecha,
  fecha_y_hora_del_evento,
  session_id, 
  id_cliente,
  event_name, 
  user_pseudo_id
  ORDER BY fecha_y_hora_del_evento ASC

