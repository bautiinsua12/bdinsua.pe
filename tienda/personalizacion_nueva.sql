
DECLARE v_fecha_inicio STRING DEFAULT '20251215'; 
DECLARE v_fecha_fin STRING DEFAULT '20260114'; 

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Personalizacion_3 AS (

WITH

data_base AS(
  SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')) AS page_location,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer')) AS page_referrer,
  event_name,
  ecommerce.transaction_id AS transaction_id,
  items.item_category AS item_category,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) AS element,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) AS component,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action')) AS action,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm')) AS crm,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) AS payment_type,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card')) AS payment_card,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%webview%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/plan%'
)

SELECT 

  MIN(fecha) AS fecha,

  session_id,

  MAX(IF(page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', TRUE, FALSE)) AS flag_sesiones_tienda_colecc_agrup_pd,

  MAX(IF(event_name = 'login', TRUE, FALSE)) AS flag_personalizacion,

  MAX(IF(event_name = 'login' AND page_referrer LIKE '%idpsesion.personal.com.ar%', TRUE, FALSE)) AS flag_personalizacion_tienda,

  MAX(IF(event_name = 'login' AND (page_referrer IS NULL OR page_referrer NOT LIKE '%idpsesion.personal.com.ar%'),TRUE,FALSE)) AS flag_personalizacion_externa,

  MAX(IF(page_location LIKE '%/cart%', TRUE, FALSE)) AS flag_carrito,

  MAX(IF(page_location LIKE '%identity-verification%', TRUE, FALSE)) AS flag_doble_factor,

  MAX(IF(event_name = 'begin_checkout' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step2,

  MAX(IF(event_name = 'add_shipping_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step3,

  MAX(IF(event_name = 'add_payment_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step4,

  MAX(IF(event_name = 'add_shipping_info' AND (payment_type LIKE '%dinero en cuenta%' OR payment_type LIKE '%personal pay%') AND
  payment_card LIKE '%personal pay%', TRUE, FALSE)) AS flag_step4_ppay,

  COUNT(IF(event_name = 'purchase' AND transaction_id IS NOT NULL AND transaction_id <> '(not set)' 
  AND item_category LIKE '%producto%' AND crm = 'full', event_name, NULL)) AS transacciones,

  COUNT(IF(event_name = 'add_to_cart' AND (page_location LIKE '%/f%' OR page_location LIKE '%/cart%'), event_name, NULL)) AS clicks_add_to_cart,


  FROM data_base
  GROUP BY session_id
)





----- Probar query con fechas fijas ------


WITH

data_base AS(
  SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')) AS page_location,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer')) AS page_referrer,
  event_name,
  ecommerce.transaction_id AS transaction_id,
  items.item_category AS item_category,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) AS element,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) AS component,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action')) AS action,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm')) AS crm,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) AS payment_type,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card')) AS payment_card,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN '20260107' AND '20260113'
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%webview%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/plan%'
)

SELECT DISTINCT
  MIN(fecha) AS fecha,

  session_id,

  MAX(IF(page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', TRUE, FALSE)) AS flag_sesiones_tienda_colecc_agrup_pd,

  MAX(IF(event_name = 'login', TRUE, FALSE)) AS flag_personalizacion_tienda,

  MAX(IF(event_name = 'login' AND page_referrer LIKE '%idpsesion.personal.com.ar%', TRUE, FALSE)) AS flag_personalizacion_tienda,

  MAX(IF(event_name = 'login' AND page_referrer NOT LIKE '%idpsesion.personal.com.ar%', TRUE, FALSE)) AS flag_personalizacion_externa,

  MAX(IF(page_location LIKE '%/cart%', TRUE, FALSE)) AS flag_carrito,

  MAX(IF(page_location LIKE '%personal-data%' AND page_location NOT LIKE '%identity-verification%', TRUE, FALSE)) AS flag_step1,

  MAX(IF(page_location LIKE '%personal-data%' AND page_location LIKE '%identity-verification%', TRUE, FALSE)) AS flag_doble_factor,

  MAX(IF(event_name = 'begin_checkout' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step2,

  MAX(IF(event_name = 'add_shipping_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step3,

  MAX(IF(event_name = 'add_payment_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step4,

  MAX(IF(event_name = 'add_shipping_info' AND (payment_type LIKE '%dinero en cuenta%' OR payment_type LIKE '%personal pay%') AND
  payment_card LIKE '%personal pay%', TRUE, FALSE)) AS flag_step4_ppay,

  COUNT(IF(event_name = 'purchase' AND transaction_id IS NOT NULL AND transaction_id <> '(not set)' 
  AND item_category LIKE '%producto%' AND crm = 'full', event_name, NULL)) AS transacciones,

  COUNT(IF(event_name = 'add_to_cart' AND (page_location LIKE '%/f%' OR page_location LIKE '%/cart%'), event_name, NULL)) AS clicks_add_to_cart,

  FROM data_base
  GROUP BY session_id






-- LOGIN desde tienda

DECLARE v_fecha_inicio STRING DEFAULT '20260107'; 
DECLARE v_fecha_fin STRING DEFAULT '20260113'; 

SELECT
  --PARSE_DATE("%Y%m%d", event_date) AS fecha,
  COUNT(DISTINCT CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING))) AS session_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'login'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') LIKE '%idpsesion.personal.com.ar%'
  --GROUP BY fecha
  --order by fecha desc



  

-- LOGIN por fuera de tienda

DECLARE v_fecha_inicio STRING DEFAULT '20260107'; 
DECLARE v_fecha_fin STRING DEFAULT '20260113'; 

SELECT
  --PARSE_DATE("%Y%m%d", event_date) AS fecha,
  COUNT(DISTINCT CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING))) AS session_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'login'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') NOT LIKE '%idpsesion.personal.com.ar%'
  



-- LOGIN tienda full 

DECLARE v_fecha_inicio STRING DEFAULT '20260107'; 
DECLARE v_fecha_fin STRING DEFAULT '20260113'; 

SELECT
  --PARSE_DATE("%Y%m%d", event_date) AS fecha,
  COUNT(DISTINCT CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING))) AS session_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'login'
  --AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') NOT LIKE '%idpsesion.personal.com.ar%'
  










----- Personalizacion join ------

DECLARE v_fecha_inicio STRING DEFAULT '20260107'; 
DECLARE v_fecha_fin STRING DEFAULT '20260113'; 

WITH 

sesiones_tienda AS (
SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,  
  CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260107' AND '20260113'
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
),

perso_tienda as (
SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260107' AND '20260113'
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'login'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') LIKE '%idpsesion.personal.com.ar%'
),

perso_externo as (
SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, '_',CAST((SELECT value.int_value FROM UNNEST(event_params)WHERE key = 'ga_session_id') AS STRING)) AS session_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20260107' AND '20260113'
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'login'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer') NOT LIKE '%idpsesion.personal.com.ar%'
)






SELECT DISTINCT
  s.fecha,
  s.session_id,

  -- Personalización externa
  IF(pe.session_id IS NOT NULL, TRUE, FALSE) AS flag_personalizo_externo,

  -- Personalización tienda
  IF(pt.session_id IS NOT NULL, TRUE, FALSE) AS flag_personalizo_tienda

FROM sesiones_tienda s

LEFT JOIN perso_tienda pt
  ON s.session_id = pt.session_id

LEFT JOIN perso_externo pe
  ON s.session_id = pe.session_id




------------------ ELEMENT Y COMPONENT ------------------------



DECLARE v_fecha_inicio STRING DEFAULT '20260112'; 
DECLARE v_fecha_fin STRING DEFAULT '20260112';

  SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  --user_pseudo_id,
  --user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')) AS page_location,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_referrer')) AS page_referrer,
  event_name,
  --ecommerce.transaction_id AS transaction_id,
  --items.item_category AS item_category,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) AS element,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action')) AS action,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm')) AS crm,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) AS payment_type,
  --LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card')) AS payment_card,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
  --LEFT JOIN UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
  AND device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'impression'
  AND LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) like '%conv%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%webview%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/plan%'



  