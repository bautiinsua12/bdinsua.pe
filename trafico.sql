

DECLARE v_fecha_inicio STRING DEFAULT '20260412'; 
DECLARE v_fecha_fin STRING DEFAULT '20260412';

WITH
trafico AS (
SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  event_timestamp,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  device.category AS device_category
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'page_view'
  --QUALIFY ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp ASC) = 1
),

market AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  ecommerce.transaction_id AS transaction_id,
  items.item_name AS producto,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS items_purchased,
  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
GROUP BY fecha, user_pseudo_id, session_id, transaction_id, producto
)

SELECT
  t.fecha,
  t.user_pseudo_id,
  t.session_id,
  t.session_source,
  t.session_medium,
  t.session_campaign,
  t.device_category,
  t.page_location,
  CASE 
    WHEN t.page_location LIKE '%icn=%' THEN TRUE 
    ELSE FALSE 
  END AS flag_derivacion,
  m.transaction_id,
  m.item_revenue,
  m.items_purchased,
  m.producto, 
  m.purchase_revenue
FROM trafico t
LEFT JOIN market m 
  ON t.session_id = m.session_id




---------------------------------
---------------------------------
---------------------------------



DECLARE v_fecha_inicio STRING DEFAULT '20260412'; 
DECLARE v_fecha_fin STRING DEFAULT '20260412';

WITH
derivaciones_home AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND event_name = 'page_view'
  AND ((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%ici=tienda_carrousel_5_market_personal%'
  OR (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%ici=header_mktplogo%')

UNION DISTINCT

SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'ui_interaction'
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND (`telecom-bq.funciones.ga4_params`('ecosystem', event_params).string_value) = 'personal :: tienda'
  AND (`telecom-bq.funciones.ga4_params`('section', event_params).string_value) = 'header'
  AND (`telecom-bq.funciones.ga4_params`('element', event_params).string_value) = 'market by personal'
  AND (`telecom-bq.funciones.ga4_params`('component', event_params).string_value) in ('menu header', 'menu')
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
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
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
FROM derivaciones_home a
LEFT JOIN market b
ON a.fecha = b.fecha
AND a.session_id = b.session_id



---------------------------------
---------------------------------
---------------------------------



DECLARE v_fecha_inicio STRING DEFAULT '20260412'; 
DECLARE v_fecha_fin STRING DEFAULT '20260412';

SELECT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  EXTRACT(HOUR FROM DATETIME(TIMESTAMP_MICROS(event_timestamp),"America/Argentina/Buenos_Aires")) AS hora,
  user_pseudo_id,
  CONCAT(user_pseudo_id,'_',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  SAFE_CAST((SELECT value.int_value FROM UNNEST(user_properties) WHERE key = 'user_id_dimension') AS INT64) AS id_cliente,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') AS page_referrer,
  session_traffic_source_last_click.cross_channel_campaign.source AS session_source,
  session_traffic_source_last_click.cross_channel_campaign.medium AS session_medium,
  session_traffic_source_last_click.cross_channel_campaign.campaign_name AS session_campaign,
  SUM(CASE WHEN event_name = 'purchase' THEN items.quantity ELSE 0 END) AS items_purchased,
  SUM(items.item_revenue) AS item_revenue,
  MAX(ecommerce.purchase_revenue) AS purchase_revenue,
  ecommerce.transaction_id AS transaction_id,
  COUNT(*) AS event_count
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL 
  GROUP BY fecha, hora, user_pseudo_id, session_id, id_cliente, page_location, page_referrer, session_source, session_medium, session_campaign, transaction_id






