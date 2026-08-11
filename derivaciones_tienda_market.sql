

-- ASISTENCIA TIENDA AL MARKET

DECLARE v_fecha_inicio STRING DEFAULT '20260101'; 
DECLARE v_fecha_fin STRING DEFAULT '20260204'; 

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Asistencia_Tienda AS (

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
)







-- ASISTENCIA TIENDA AL MARKET

DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(yesterday_date3 AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(yesterday_date AS STRING), '-', '');

DELETE FROM telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Asistencia_Tienda
WHERE fecha BETWEEN yesterday_date3 AND yesterday_date;

INSERT INTO telecom-bq.TEMP_Bauti_e4.Ecommerce_Mrktp_Asistencia_Tienda

WITH
derivaciones_home AS (
SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
  AND device.web_info.hostname = 'market.personal.com.ar'
  AND ((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%ici=tienda_carrousel_5_market_personal%'
  OR (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%ici=header_mktplogo%')


UNION DISTINCT

SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
  AND event_name = 'ui_interaction'
  AND device.web_info.hostname = 'www.tienda.personal.com.ar'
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
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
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





-- VERIFICACION DE DERIVACIONES HEADER CROSS

SELECT DISTINCT
  DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
  user_pseudo_id,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260120' AND '20260203'
  AND event_name = 'ui_interaction'
  AND device.web_info.hostname in ('www.personal.com.ar','www.tienda.personal.com.ar')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'ecosystem') in ('personal :: home', 'personal :: tienda')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'section') = 'header'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') = 'market by personal'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'menu header'