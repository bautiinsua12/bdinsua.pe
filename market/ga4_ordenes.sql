--FECHA DE SALIDA DE MRKTPLACE 22 DE DICIEMBRE 2025


----------------------------
ORDENES GA4
----------------------------

DECLARE v_fecha_inicio STRING DEFAULT '20260101'; 
DECLARE v_fecha_fin STRING DEFAULT '20260131';

SELECT 
  DATE(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires") AS fecha,
  SAFE_CAST(ecommerce.transaction_id AS INT64) AS transaction_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  items.item_name,
  items.affiliation,
  items.item_category,
  items.item_category2,
  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
GROUP BY
  fecha, 
  transaction_id,
  id_cliente, 
  item_name,
  affiliation,
  item_category,
  item_category2
ORDER BY fecha desc


----------------------------
ORDENES GA4 DIA EN CURSO
----------------------------
SELECT 
  DATE(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires") AS fecha,
  SAFE_CAST(ecommerce.transaction_id AS INT64) AS transaction_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  items.item_id,
  items.item_name,
  items.item_brand,
  items.affiliation,
  items.item_variant,
  items.item_category,
  items.item_category2,
  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
LEFT JOIN UNNEST(items) AS items
WHERE device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
GROUP BY
  fecha, 
  transaction_id,
  id_cliente, 
  item_id,
  item_name,
  item_brand,
  affiliation,
  item_variant,
  item_category,
  item_category2
ORDER BY fecha desc



----------------------------
NAVEGACION GA4
----------------------------

DECLARE v_fecha_inicio STRING DEFAULT '20260601'; 
DECLARE v_fecha_fin STRING DEFAULT '20260617';
  
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S',TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  event_name,
  device.category AS device_category,
  device.web_info.browser as browser,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  COUNT(*) AS event_count,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
  --AND event_name = ''
  --AND SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) = 58839
  --AND user_pseudo_id = '1554630845.1781014436'
  --AND CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) = '993829406.1777046953_1781110753'
GROUP BY ALL
  ORDER BY fecha_y_hora_del_evento ASC



----------------------------
Comparativa de pasos GA4
----------------------------

WITH 
event as (
SELECT
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties)WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  MAX(CASE WHEN event_name = 'add_shipping_info' THEN 1 ELSE 0 END) AS tiene_shipping,
  MAX(CASE WHEN event_name = 'add_payment_info' THEN 1 ELSE 0 END) AS tiene_payment,
  device.category AS device_category
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260610' AND '20260610'
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name IN ('add_shipping_info', 'add_payment_info')
  AND user_pseudo_id = '1245283277.1776948493' 
GROUP BY ALL)

SELECT * 
FROM event 
WHERE tiene_payment > tiene_shipping




----------------------------
FUNNEL DE CONVERSION SECUENCIAL
----------------------------

WITH sesiones AS (

SELECT
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  user_pseudo_id,
  MAX(CASE WHEN event_name IN ('page_view','view_home','view_item','view_cart')AND NOT REGEXP_CONTAINS(COALESCE((SELECT value.string_value FROM UNNEST(event_params)WHERE key = 'page_location'),''),r'/pedido') THEN 1 ELSE 0 END) AS step_1,
  MAX(CASE WHEN event_name = 'begin_checkout' THEN 1 ELSE 0 END) AS step_2,
  MAX(CASE WHEN event_name = 'add_shipping_info' THEN 1 ELSE 0 END) AS step_3,
  MAX(CASE WHEN event_name = 'add_payment_info' THEN 1 ELSE 0 END) AS step_4,
  MAX(CASE WHEN event_name = 'purchase' THEN 1 ELSE 0 END) AS step_5
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260101' AND '20260617'
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name IN ('page_view','view_home','view_item','view_cart','begin_checkout','add_shipping_info','add_payment_info','purchase')
GROUP BY 1,2
)

SELECT
  '1 - Market - Categorias - Product detail' AS step,
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT session_id) AS sesiones
FROM sesiones
WHERE step_1 = 1

UNION ALL

SELECT
  '2 - Checkout',
  COUNT(DISTINCT user_pseudo_id),
  COUNT(DISTINCT session_id)
FROM sesiones
WHERE step_1 = 1 AND step_2 = 1

UNION ALL

SELECT
  '3 - Shipping Info',
  COUNT(DISTINCT user_pseudo_id),
  COUNT(DISTINCT session_id)
FROM sesiones
WHERE step_1 = 1 AND step_2 = 1 AND step_3 = 1

UNION ALL

SELECT
  '4 - Payment Info',
  COUNT(DISTINCT user_pseudo_id),
  COUNT(DISTINCT session_id)
FROM sesiones
WHERE step_1 = 1 AND step_2 = 1 AND step_3 = 1 AND step_4 = 1

UNION ALL

SELECT
  '5 - Purchase',
  COUNT(DISTINCT user_pseudo_id),
  COUNT(DISTINCT session_id)
FROM sesiones
WHERE step_1 = 1 AND step_2 = 1 AND step_3 = 1 AND step_4 = 1 AND step_5 = 1

ORDER BY step;
















