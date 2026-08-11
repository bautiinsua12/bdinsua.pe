

-- ASISTENCIA FLOW AL MARKET

WITH
derivaciones_flow AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260203' AND '20260203'
AND event_name = 'ui_interaction'
AND device.web_info.hostname = 'www.tienda.personal.com.ar'
AND (`telecom-bq.funciones.ga4_params`('ecosystem', event_params).string_value) = 'personal :: landings'
AND (`telecom-bq.funciones.ga4_params`('screen_name', event_params).string_value) LIKE '%flow-home%'
AND (`telecom-bq.funciones.ga4_params`('section', event_params).string_value) = 'header'
AND (`telecom-bq.funciones.ga4_params`('element', event_params).string_value) = 'market by personal'
AND (`telecom-bq.funciones.ga4_params`('component', event_params).string_value) = 'menu header'
),

market AS (
SELECT 
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  ecommerce.transaction_id AS transaction_id,
  items.item_name AS producto
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`,
UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN '20260203' AND '20260203'
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
)

SELECT DISTINCT
  a.fecha,
  a.user_pseudo_id,
  a.session_id,
  a.page_location,
  b.transaction_id,
  b.producto
FROM derivaciones_flow a
LEFT JOIN market b
ON a.fecha = b.fecha
AND a.session_id = b.session_id
