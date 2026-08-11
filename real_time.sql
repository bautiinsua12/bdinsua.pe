
--FECHA DE SALIDA DE MRKTPLACE 22 DE DICIEMBRE 2025

--- REAL TIME GENERAL ---

SELECT 
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id,
  event_name,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  device.web_info.hostname AS hostname,
  device.category AS device_category,
  device.mobile_brand_name AS device_brand,
  device.mobile_model_name AS device_model,
  ecommerce.transaction_id AS transaction_id,
COUNT(*) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
WHERE device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
GROUP BY
  fecha,
  hora,
  user_pseudo_id,
  session_id,
  event_name,
  page_location,
  hostname,
  device_category,
  device_brand,
  device_model,
  transaction_id


--- REAL TIME ITEMS ---

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  device.category AS device_category,
  geo.city AS city,
  event_name,

  items.item_id,
  items.item_name,
  items.item_brand,
  items.item_variant,
  items.item_category,
  items.item_category2,
  items.item_category3,
  items.item_list_name,

  SUM(CASE WHEN event_name = 'view_item_list' THEN items.quantity ELSE 0 END) AS items_viewed_in_list,
  SUM(CASE WHEN event_name = 'select_item' THEN items.quantity ELSE 0 END) AS items_clicked_in_list,
  SUM(CASE WHEN event_name = 'view_item' THEN items.quantity ELSE 0 END) AS items_viewed,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS items_purchased,

  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_list_price') AS item_list_price,
  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_regular_price') AS item_regular_price,
  (SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_regular_discount') AS item_regular_discount,

  COALESCE((SELECT value.string_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount'),
    CAST((SELECT value.double_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING),
    CAST((SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_ct_discount') AS STRING)
  ) AS item_ct_discount,

  (SELECT value.int_value FROM UNNEST(item_params) WHERE key = 'item_delivery_price') AS item_delivery_price,

  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  ecommerce.transaction_id AS transaction_id,
  COUNT(*) AS event_count

FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
LEFT JOIN UNNEST(items) AS items
WHERE device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
GROUP BY
  fecha,
  hora,
  user_pseudo_id,
  event_name,
  session_id,
  page_location,
  page_referrer,
  device_category,
  city,
  item_id,
  item_name,
  item_brand,
  item_variant,
  item_category,
  item_category2,
  item_category3,
  item_list_name,
  item_list_price,
  item_regular_price,
  item_regular_discount,
  item_ct_discount,
  item_delivery_price,
  transaction_id



  --- REAL TIME 1 MRTKP ---

WITH intraday AS (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires")) AS hora,
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  COUNT(DISTINCT IF(event_name = 'purchase' AND ecommerce.transaction_id IS NOT NULL AND ecommerce.transaction_id <> '(not set)',ecommerce.transaction_id, NULL)) AS ventas,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS productos_vendidos
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_intraday_*`
LEFT JOIN UNNEST(items) AS items
WHERE device.web_info.hostname = 'market.personal.com.ar'
GROUP BY
  fecha,
  hora
),  

history AS (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires")) AS hora,
  COUNT(DISTINCT user_pseudo_id) AS usuarios,
  COUNT(DISTINCT CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING))) AS sesiones,
  COUNT(DISTINCT IF(event_name = 'purchase'AND ecommerce.transaction_id IS NOT NULL AND ecommerce.transaction_id <> '(not set)',ecommerce.transaction_id, NULL)) AS ventas,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS productos_vendidos
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN REPLACE(CAST(CURRENT_DATE('America/Argentina/Buenos_Aires') - 7 AS STRING), "-", "")
    AND REPLACE(CAST(CURRENT_DATE('America/Argentina/Buenos_Aires') - 1 AS STRING), "-", "")
    AND device.web_info.hostname = 'market.personal.com.ar'
GROUP BY
  fecha,
  hora
)

SELECT * FROM history
UNION ALL
SELECT * FROM intraday
ORDER BY fecha DESC, hora DESC

