DECLARE v_fecha_inicio STRING DEFAULT '20250501'; 
DECLARE v_fecha_fin STRING DEFAULT '20250819'; 

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_PPAY_Errores_Pago AS (

WITH

-- Sesiones que eligieron PPAY en tienda
tienda AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'/checkout/[^/]+/([^/]+)/payment') AS cart_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) = 'continuar'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action')) = 'click'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) = 'metodo de pago'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2')) = 'personal pay'
GROUP BY fecha, session_id, cart_id
),

-- Compras en Tienda (con PPAY)
compras_tienda AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  SPLIT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'transaction_id'), "-")[SAFE_OFFSET(0)] AS cart_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`,
  UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin 
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
  AND ecommerce.transaction_id <> '(not set)'
  AND items.item_category LIKE '%producto%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card')) LIKE '%personal pay%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) IN ('dinero en cuenta', 'credito', '2 tarjetas')
GROUP BY fecha, session_id, cart_id
),

errores_tienda AS (
SELECT *
FROM (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id, 
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'),r'/checkout/[^/]+/([^/]+)/payment') AS cart_id,
  CONCAT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')," :: ",(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason')) AS error,
  user_pseudo_id,
  event_timestamp
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')) LIKE '%personal pay%'
) sub
  QUALIFY ROW_NUMBER() OVER (PARTITION BY user_pseudo_id, cart_id ORDER BY event_timestamp DESC) = 1
),


-- Compras en PPAY
compras_ppay AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'cartId') AS cart_id
FROM `teco-prod-datalake-8f6a.analytics_297176671.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'operation_success'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'business_unit')) = 'tienda personal'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_method')) = 'dinero en cuenta personal pay'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'banking_entity')) = 'personal pay'
GROUP BY fecha, cart_id
),

errores_ppay AS (
SELECT *
FROM (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  COALESCE((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'cartId'),
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'),r'(?:\?|&)cartId=([^&]+)')) AS cart_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name')) AS error,
  event_timestamp
FROM `teco-prod-datalake-8f6a.analytics_297176671.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND ((event_name = 'app_error' AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'business_unit')) = 'tienda personal')
  OR (event_name = 'page_view'
    AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'business_unit')) = 'tienda personal'
    AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'operation_type')) = 'tienda personal'
    AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name')) NOT LIKE 'paga con la billetera%'
    AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name')) NOT LIKE 'selecciona tu medio de pago')
    ) 
) 
sub
QUALIFY ROW_NUMBER() OVER (PARTITION BY cart_id ORDER BY event_timestamp DESC) = 1
)


SELECT
  COALESCE(t.fecha, ct.fecha, et.fecha, cp.fecha, ep.fecha) AS fecha,
  t.session_id,
  COALESCE(t.cart_id, ct.cart_id, et.cart_id, cp.cart_id, ep.cart_id) AS cart_id,
  MAX(IF(t.session_id IS NOT NULL, TRUE, FALSE)) AS flag_click_en_ppay, 
  MAX(IF(ct.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_compro_tienda, 
  MAX(IF(et.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_error_tienda, 
  ANY_VALUE(et.error) AS error_tienda,
  MAX(IF(cp.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_compro_ppay, 
  MAX(IF(ep.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_error_ppay, 
  ANY_VALUE(ep.error) AS error_ppay
FROM tienda t 
LEFT JOIN compras_tienda ct
  ON t.cart_id = ct.cart_id
LEFT JOIN errores_tienda et
  ON t.cart_id = et.cart_id
FULL OUTER JOIN compras_ppay cp
  ON t.cart_id = cp.cart_id
FULL OUTER JOIN errores_ppay ep
  ON t.cart_id = ep.cart_id
GROUP BY fecha, t.session_id, cart_id


/*
SELECT
  fecha,
  flag_click_en_ppay,
  flag_compro_tienda,
  flag_compro_ppay,
  flag_error_tienda,
  flag_error_ppay,
  COUNT(*) AS q_sesiones
FROM base
GROUP BY fecha, flag_click_en_ppay, flag_compro_tienda, flag_compro_ppay, flag_error_tienda, flag_error_ppay
ORDER BY fecha, flag_compro_tienda DESC, flag_compro_ppay DESC, flag_error_tienda DESC, flag_error_ppay DESC;*/

)







DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST('2025-08-17' AS STRING), "-", "");
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST('2025-08-17' AS STRING), "-", "");


WITH

-- Sesiones que eligieron PPAY en tienda
tienda AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2')) AS payment_method,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'/checkout/[^/]+/([^/]+)/payment') AS cart_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'form_interaction'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) = 'continuar'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action')) = 'click'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) = 'metodo de pago'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2')) = 'personal pay'
GROUP BY fecha, fecha_y_hora_del_evento, session_id, payment_method, cart_id
),

-- Compras en Tienda (con PPAY)
compras_tienda AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  SPLIT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'transaction_id'), "-")[SAFE_OFFSET(0)] AS cart_id,
  CONCAT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card'),'::',(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) AS payment_method
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`,
  UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin 
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
  AND ecommerce.transaction_id <> '(not set)'
  AND items.item_category LIKE '%producto%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card')) LIKE '%personal pay%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) IN ('dinero en cuenta', 'credito', '2 tarjetas')
GROUP BY fecha, fecha_y_hora_del_evento, session_id, cart_id, payment_method
),

-- Errores en Tienda con PPAY
errores_tienda AS (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id, 
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'), r'/checkout/[^/]+/([^/]+)/payment') AS cart_id,
  CONCAT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message'), " :: ",(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason')) AS error
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'error_web'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')) LIKE '%personal pay%'
GROUP BY fecha, fecha_y_hora_del_evento, session_id, cart_id, error
),

-- Compras en PPAY
compras_ppay AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'cartId') AS cart_id
FROM `teco-prod-datalake-8f6a.analytics_297176671.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'operation_success'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'business_unit')) = 'tienda personal'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_method')) = 'dinero en cuenta personal pay'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'banking_entity')) = 'personal pay'
GROUP BY fecha, fecha_y_hora_del_evento, cart_id
),

-- Errores PPAY 
errores_ppay AS (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'cartId') AS cart_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message')) AS error_message
FROM `teco-prod-datalake-8f6a.analytics_297176671.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'app_error'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'business_unit')) = 'tienda personal'
GROUP BY fecha, fecha_y_hora_del_evento, cart_id, error_message

UNION ALL

SELECT  
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  PARSE_DATETIME('%Y-%m-%d %H:%M:%S', FORMAT_TIMESTAMP('%Y-%m-%d %H:%M:%S', TIMESTAMP_MICROS(event_timestamp), '-03')) AS fecha_y_hora_del_evento,
  REGEXP_EXTRACT((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location'),r'(?:\?|&)cartId=([^&]+)') AS cart_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name')) AS error_message
FROM `teco-prod-datalake-8f6a.analytics_297176671.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND event_name = 'page_view'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'business_unit')) = 'tienda personal'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'operation_type')) = 'tienda personal'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name')) NOT LIKE 'paga con la billetera de personal y activa estos beneficios' 
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'screen_name')) NOT LIKE 'selecciona tu medio de pago'
GROUP BY fecha, fecha_y_hora_del_evento, cart_id, error_message
),


/*
-- SELECT FINAL
SELECT
  COALESCE(t.fecha, ct.fecha, et.fecha, cp.fecha, ep.fecha) AS fecha,
  t.session_id,
  COALESCE(t.cart_id, ct.cart_id, et.cart_id, cp.cart_id, ep.cart_id) AS cart_id,
  MAX(IF(t.session_id IS NOT NULL, TRUE, FALSE)) AS flag_click_en_ppay, 
  MAX(IF(ct.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_compro_tienda, 
  MAX(IF(et.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_error_tienda, 
  et.error AS error_message_tienda, 
  MAX(IF(cp.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_compro_ppay, 
  MAX(IF(ep.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_error_ppay, 
  ep.error_message AS error_message_ppay
FROM tienda t 
LEFT JOIN compras_tienda ct
  ON t.session_id = ct.session_id AND t.cart_id = ct.cart_id
LEFT JOIN errores_tienda et
  ON t.session_id = et.session_id AND t.cart_id = et.cart_id
FULL OUTER JOIN compras_ppay cp
  ON t.cart_id = cp.cart_id
FULL OUTER JOIN errores_ppay ep
  ON t.cart_id = ep.cart_id
GROUP BY all*/

base AS (
  SELECT
  COALESCE(t.fecha, ct.fecha, et.fecha, cp.fecha, ep.fecha) AS fecha,
  t.session_id,
  COALESCE(t.cart_id, ct.cart_id, et.cart_id, cp.cart_id, ep.cart_id) AS cart_id,
  MAX(IF(t.session_id IS NOT NULL, TRUE, FALSE)) AS flag_click_en_ppay, 
  MAX(IF(ct.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_compro_tienda, 
  MAX(IF(et.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_error_tienda, 
  et.error AS error_message_tienda, 
  MAX(IF(cp.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_compro_ppay, 
  MAX(IF(ep.cart_id IS NOT NULL, TRUE, FALSE)) AS flag_error_ppay, 
  ep.error_message AS error_message_ppay
FROM tienda t 
LEFT JOIN compras_tienda ct
  ON t.session_id = ct.session_id AND t.cart_id = ct.cart_id
LEFT JOIN errores_tienda et
  ON t.session_id = et.session_id AND t.cart_id = et.cart_id
FULL OUTER JOIN compras_ppay cp
  ON t.cart_id = cp.cart_id
FULL OUTER JOIN errores_ppay ep
  ON t.cart_id = ep.cart_id
GROUP BY all
)

SELECT
  fecha,
  flag_click_en_ppay,
  flag_compro_tienda,
  flag_compro_ppay,
  flag_error_tienda,
  flag_error_ppay,
  COUNT(*) AS q_sesiones
FROM base
GROUP BY fecha, flag_click_en_ppay, flag_compro_tienda, flag_compro_ppay, flag_error_tienda, flag_error_ppay
ORDER BY fecha, flag_compro_tienda DESC, flag_compro_ppay DESC, flag_error_tienda DESC, flag_error_ppay DESC;

 