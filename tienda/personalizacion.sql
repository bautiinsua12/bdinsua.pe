
  /*
fecha
session_id_tienda
session_id_personalizada
session_id_carrito
session_id_step_1
session_id_doble_factor
session_id_step_2
session_id_step_3
session_id_step_4
session_id_ventas_full
transaction_id
*/



with

sesiones as (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,  
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/cart%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout%'
GROUP BY ALL
),   

personalizadas as (
SELECT  
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') as component
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'impression'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') LIKE '%se actualizaron los precios para el dni%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
GROUP BY ALL
),

carrito as (
SELECT  
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')  LIKE '%/cart%'
GROUP BY ALL
),

step_1 as (
SELECT  
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')  LIKE '%personal-data%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%identity-verification%'
GROUP BY ALL
),

doble_factor as (
SELECT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,  
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')  LIKE '%personal-data%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')  LIKE '%identity-verification%'
GROUP BY ALL
),

step_2 as (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') as crm
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'begin_checkout'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
GROUP BY ALL
),

step_3 as (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') as crm
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'add_shipping_info'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
GROUP BY ALL
),

step_4 as (
SELECT  
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') as crm
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name in ('add_payment_info')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
GROUP BY ALL

UNION ALL 

SELECT  
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
  --(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') as crm
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name in ('add_shipping_info')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type') in ('dinero en cuenta','personal pay')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card') = 'personal pay'
GROUP BY ALL
),

ventas_full as (
SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  --user_pseudo_id,
  ecommerce.transaction_id AS transaction_id,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`,
  UNNEST(items) AS items
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND event_name = 'purchase'
  AND ecommerce.transaction_id IS NOT NULL
  AND ecommerce.transaction_id <> '(not set)'
  -- AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') like '%fan|full|FULL|Full|(not set)%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
  AND items.item_category LIKE '%producto%'
GROUP BY ALL
)


SELECT 
s.fecha as fecha,
s.session_id as session_id_t,
p.session_id as session_id_p,
c.session_id as session_id_c,
s1.session_id as session_id_s1,
d.session_id as session_id_df,
s2.session_id as session_id_s2,
s3.session_id as session_id_s3,
s4.session_id as session_id_s4,
v.session_id as session_id_v,
v.transaction_id as trx_v
FROM sesiones s 
FULL OUTER JOIN personalizadas p
ON s.session_id = p.session_id
FULL OUTER JOIN carrito c
ON s.session_id = c.session_id
FULL OUTER JOIN step_1 s1
ON s.session_id = s1.session_id
FULL OUTER JOIN doble_factor d
ON s.session_id = d.session_id
FULL OUTER JOIN step_2 s2
ON s.session_id = s2.session_id
FULL OUTER JOIN step_3 s3
ON s.session_id = s3.session_id
FULL OUTER JOIN step_4 s4
ON s.session_id = s4.session_id
FULL OUTER JOIN ventas_full v
ON s.session_id = v.session_id





----------------------------------------
WITH

sesiones AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,  
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    -- AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/cart%'
    -- AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout%'
),

personalizadas AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'impression'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') LIKE '%se actualizaron los precios para el dni%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
),

carrito AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%/cart%'
),

step_1 AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id  
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%personal-data%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%identity-verification%'
),

doble_factor AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,  
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%personal-data%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%identity-verification%'
),

step_2 AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id  
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'begin_checkout'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
),

step_3 AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'add_shipping_info'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%payment%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
),

step_4 AS (
  SELECT 
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name IN ('add_payment_info')
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'

  UNION DISTINCT

  SELECT 
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name IN ('add_shipping_info')
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%tienda.personal.com.ar/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') LIKE 'full'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type') IN ('dinero en cuenta','personal pay')
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card') = 'personal pay'
),

ventas_full AS (
  SELECT distinct
    PARSE_DATE("%Y%m%d", event_date) AS fecha,
    CONCAT(user_pseudo_id, "_",CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    ecommerce.transaction_id AS transaction_id
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`,
    UNNEST(items) AS items
  WHERE device.web_info.hostname = 'tienda.personal.com.ar'
    AND event_name = 'purchase'
    AND ecommerce.transaction_id IS NOT NULL
    AND ecommerce.transaction_id <> '(not set)'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
    AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
    AND items.item_category LIKE '%producto%'
),

base AS (
  SELECT fecha, session_id FROM sesiones
  UNION DISTINCT SELECT fecha, session_id FROM personalizadas
  UNION DISTINCT SELECT fecha, session_id FROM carrito
  UNION DISTINCT SELECT fecha, session_id FROM step_1
  UNION DISTINCT SELECT fecha, session_id FROM doble_factor
  UNION DISTINCT SELECT fecha, session_id FROM step_2
  UNION DISTINCT SELECT fecha, session_id FROM step_3
  UNION DISTINCT SELECT fecha, session_id FROM step_4
  UNION DISTINCT SELECT fecha, session_id FROM ventas_full
)

SELECT
/*
  COUNT(DISTINCT s.session_id) AS session_id_tienda,
  COUNT(DISTINCT p.session_id) AS session_id_personalizada,
  COUNT(DISTINCT c.session_id) AS session_id_carrito,
  COUNT(DISTINCT s1.session_id) AS session_id_step_1,
  COUNT(DISTINCT d.session_id) AS session_id_doble_factor,
  COUNT(DISTINCT s2.session_id) AS session_id_step_2,
  COUNT(DISTINCT s3.session_id) AS session_id_step_3,
  COUNT(DISTINCT s4.session_id) AS session_id_step_4,
  COUNT(DISTINCT v.session_id) AS session_id_ventas_full,
  COUNT(DISTINCT v.transaction_id) AS trx
  */
  b.fecha,
  s.session_id AS session_id_tienda,
  p.session_id AS session_id_personalizada,
  IF(p.session_id IS NOT NULL, 'Personalizada', 'No personalizada') AS flag_personalizacion,
  c.session_id AS session_id_carrito,
  s1.session_id AS session_id_step_1,
  d.session_id AS session_id_doble_factor,
  s2.session_id AS session_id_step_2,
  s3.session_id AS session_id_step_3,
  s4.session_id AS session_id_step_4,
  v.session_id AS session_id_ventas_full,
  v.transaction_id AS trx
FROM base b
LEFT JOIN sesiones s  
  ON s.fecha = b.fecha AND s.session_id = b.session_id
LEFT JOIN personalizadas  p  
  ON p.fecha = b.fecha AND p.session_id = b.session_id
LEFT JOIN carrito c  
  ON c.fecha = b.fecha AND c.session_id = b.session_id
LEFT JOIN step_1 s1 
  ON s1.fecha = b.fecha AND s1.session_id = b.session_id
LEFT JOIN doble_factor d  
  ON d.fecha = b.fecha AND d.session_id = b.session_id
LEFT JOIN step_2 s2 
  ON s2.fecha = b.fecha AND s2.session_id = b.session_id
LEFT JOIN step_3 s3 
  ON s3.fecha = b.fecha AND s3.session_id = b.session_id
LEFT JOIN step_4 s4 
  ON s4.fecha = b.fecha AND s4.session_id = b.session_id
LEFT JOIN ventas_full v  
  ON v.fecha = b.fecha AND v.session_id = b.session_id
GROUP BY all

/*
-- ¿Qué CTE está duplicando?
SELECT 'personalizadas' AS tabla, COUNT(*) AS dups FROM (
  SELECT fecha, session_id, COUNT(*) c FROM personalizadas GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'carrito', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM carrito GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'step_1', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM step_1 GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'doble_factor', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM doble_factor GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'step_2', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM step_2 GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'step_3', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM step_3 GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'step_4', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM step_4 GROUP BY 1,2 HAVING c>1
)
UNION ALL SELECT 'ventas_full', COUNT(*) FROM (
  SELECT fecha, session_id, COUNT(*) c FROM ventas_full GROUP BY 1,2 HAVING c>1
);*/




DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST('2025-05-01' AS STRING), "-", ""); --REPLACE(CAST(CURRENT_DATE("America/Argentina/Buenos_Aires") -2 AS STRING), "-", "");
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST('2025-08-11' AS STRING), "-", ""); --REPLACE(CAST(CURRENT_DATE("America/Argentina/Buenos_Aires") -1 AS STRING), "-", "");

--create or replace table as
--DELETE FROM ... fecha BETWEEN v_fecha_inicio AND v_fecha_fin;
--INSERT INTO

WITH

data_base AS(
SELECT DISTINCT
PARSE_DATE("%Y%m%d", event_date) AS fecha,
--DATETIME(event_timestamp, 'America/Argentina/Buenos_Aires') AS datetime,
user_pseudo_id AS cookie,
user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')) AS page_location,
event_name,
ecommerce.transaction_id AS transaction_id,
items.item_category AS item_category,
LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) AS element,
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
)

-- Aggregated data base

SELECT DISTINCT
fecha,
cookie,
session_id,
MAX(IF(page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', TRUE, FALSE)) AS flag_sesiones_tienda_colecc_agrup_pd,
MAX(IF(event_name = 'impression' AND element LIKE '%se actualizaron los precios para el dni%', TRUE, FALSE)) AS flag_personalizacion,
MAX(IF(page_location LIKE '%/cart%', TRUE, FALSE)) AS flag_carrito,
MAX(IF(page_location LIKE '%personal-data%' AND page_location NOT LIKE '%identity-verification%', TRUE, FALSE)) AS flag_step1,
MAX(IF(page_location LIKE '%personal-data%' AND page_location LIKE '%identity-verification%', TRUE, FALSE)) AS flag_doble_factor,
MAX(IF(event_name = 'begin_checkout' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step2,
MAX(IF(event_name = 'add_shipping_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step3,
MAX(IF(event_name = 'add_payment_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step4,
MAX(IF(event_name = 'add_shipping_info' AND (payment_type LIKE '%dinero en cuenta%' OR payment_type LIKE '%personal pay%') AND
payment_card LIKE '%personal pay%', TRUE, FALSE)) AS flag_step4_ppay,
COUNT(DISTINCT IF(event_name = 'purchase' AND transaction_id IS NOT NULL AND transaction_id <> '(not set)' 
AND item_category LIKE '%producto%' AND crm = 'full', transaction_id, NULL)) AS transacciones,
COUNT(IF(event_name = 'add_to_cart' AND (page_location LIKE '%/f%' OR page_location LIKE '%/cart%'), event_name, NULL)) AS clicks_add_to_cart,
FROM data_base
GROUP BY fecha, cookie, session_id














----------- Query final que armo Valen ----------------

DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST('2025-05-01' AS STRING), "-", ""); --REPLACE(CAST(CURRENT_DATE("America/Argentina/Buenos_Aires") -2 AS STRING), "-", "");
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST('2025-08-11' AS STRING), "-", ""); --REPLACE(CAST(CURRENT_DATE("America/Argentina/Buenos_Aires") -1 AS STRING), "-", "");

--create or replace table as
--DELETE FROM ... fecha BETWEEN v_fecha_inicio AND v_fecha_fin;
--INSERT INTO

WITH

data_base AS(
  SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id AS cookie,
  user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')) AS page_location,
  event_name,
  ecommerce.transaction_id AS transaction_id,
  items.item_category AS item_category,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element')) AS element,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component')) AS component,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm')) AS crm,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_type')) AS payment_type,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'payment_card')) AS payment_card,
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250729`
  LEFT JOIN UNNEST(items) AS items
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/flow%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/checkout/portabilidad%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/checkout%'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%/flow/portabilidad%'
)

  
SELECT DISTINCT
  fecha,
  cookie,
  session_id,
  MAX(IF(page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', TRUE, FALSE)) AS flag_sesiones_tienda_colecc_agrup_pd,
  MAX(IF(event_name = 'impression' AND element LIKE '%se actualizaron los precios para el dni%', TRUE, FALSE)) AS flag_personalizacion,
  MAX(IF(event_name = 'impression' AND element LIKE '%se actualizaron los precios para el dni%', component, NULL)) AS component,
  MAX(IF(page_location LIKE '%/cart%', TRUE, FALSE)) AS flag_carrito,
  MAX(IF(page_location LIKE '%personal-data%' AND page_location NOT LIKE '%identity-verification%', TRUE, FALSE)) AS flag_step1,
  MAX(IF(page_location LIKE '%personal-data%' AND page_location LIKE '%identity-verification%', TRUE, FALSE)) AS flag_doble_factor,
  MAX(IF(event_name = 'begin_checkout' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step2,
  MAX(IF(event_name = 'add_shipping_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step3,
  MAX(IF(event_name = 'add_payment_info' AND page_location LIKE '%checkout%' AND crm = 'full', TRUE, FALSE)) AS flag_step4,
  MAX(IF(event_name = 'add_shipping_info' AND (payment_type LIKE '%dinero en cuenta%' OR payment_type LIKE '%personal pay%') 
  AND payment_card LIKE '%personal pay%', TRUE, FALSE)) AS flag_step4_ppay,
  COUNT(DISTINCT IF(event_name = 'purchase' AND transaction_id IS NOT NULL AND transaction_id <> '(not set)' 
  AND item_category LIKE '%producto%' AND crm = 'full', transaction_id, NULL)) AS transacciones,
  COUNT(IF(event_name = 'add_to_cart' AND (page_location LIKE '%/f%' OR page_location LIKE '%/cart%'), event_name, NULL)) AS clicks_add_to_cart,
  FROM data_base
  GROUP BY fecha, cookie, session_id
  ORDER BY flag_personalizacion desc


WITH

data_base AS(
  SELECT DISTINCT
  PARSE_DATE("%Y%m%d", event_date) AS fecha,
  user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
  LOWER((SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')) AS page_location,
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
)

SELECT DISTINCT
  MIN(fecha) AS fecha,
  session_id,
  MAX(IF(page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', TRUE, FALSE)) AS flag_sesiones_tienda_colecc_agrup_pd,
  MAX(IF(event_name = 'impression' AND element LIKE '%se actualizaron los precios para el dni%' AND page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', TRUE, FALSE)) AS flag_personalizacion,
  MAX(IF(event_name = 'impression' AND element LIKE '%se actualizaron los precios para el dni%' AND page_location NOT LIKE '%/cart%' AND page_location NOT LIKE '%/checkout%', 'z - ' || component, 'A')) AS component,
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