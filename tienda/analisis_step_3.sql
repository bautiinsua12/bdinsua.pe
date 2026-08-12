DECLARE v_fecha_inicio1 STRING DEFAULT REPLACE(CAST(CURRENT_DATE('America/Argentina/Buenos_Aires') -2 AS STRING), "-", "");
DECLARE v_fecha_fin1 STRING DEFAULT REPLACE(CAST(CURRENT_DATE('America/Argentina/Buenos_Aires') -1 AS STRING), "-", "");

WITH

base_de_datos AS(
SELECT DISTINCT
CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) AS fecha,
DATETIME_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS event_timestamp,
user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
event_name,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS crm,
ecommerce.transaction_id AS transaction_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio1 AND v_fecha_fin1
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/flow%'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location')NOT LIKE '%checkout/portabilidad%'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%flow/checkout%'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%portabilidad/checkout%'
GROUP BY ALL
),

sesiones_step3 AS(
SELECT
fecha,
session_id
FROM base_de_datos
WHERE event_name = 'add_shipping_info'
AND crm = 'full'
GROUP BY ALL
),

sesiones_personalizadas AS(
SELECT
fecha,
session_id,
SPLIT(component, ' :: ')[OFFSET(1)] AS tipo_de_usuario
FROM base_de_datos
WHERE event_name = 'impression'
AND element LIKE '%se actualizaron los precios para el dni%'
AND page_location NOT LIKE '%checkout%'
AND page_location NOT LIKE '%cart%'
GROUP BY ALL
),

sesiones_con_error_en_checkout AS(
SELECT
fecha,
session_id,
event_timestamp,
error_reason || " : " || error_message AS error,
ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp DESC) AS ROW_NUM
FROM base_de_datos
WHERE event_name = 'error_web'
AND page_location LIKE '%checkout%'
AND error_reason IS NOT NULL
GROUP BY ALL
ORDER BY session_id ASC, ROW_NUM ASC
),

sesiones_con_compra AS(
SELECT
fecha,
session_id,
transaction_id
FROM base_de_datos
WHERE transaction_id IS NOT NULL
AND transaction_id <> '(not set)'
AND event_name = 'purchase'
GROUP BY ALL
)

SELECT DISTINCT
a.fecha,
a.session_id,
MAX(IF(b.session_id IS NOT NULL, TRUE, FALSE)) AS sesion_personalizada,
MIN(IF(b.session_id IS NOT NULL, b.tipo_de_usuario, 'Z - sin identificar')) AS tipo_de_usuario_personalizado,
MAX(IF(c.session_id IS NOT NULL, TRUE, FALSE)) AS sesion_con_error,
MIN(IF(c.session_id IS NOT NULL, c.error, 'Z - sin error en STEP 3')) AS ultimo_error_step3,
MAX(IF(d.session_id IS NOT NULL, TRUE, FALSE)) AS compra,
MAX(IF(d.session_id IS NOT NULL, d.transaction_id, NULL)) AS transaction_id
FROM sesiones_step3 a
LEFT JOIN sesiones_personalizadas b
ON a.session_id = b.session_id
LEFT JOIN (SELECT * FROM sesiones_con_error_en_checkout WHERE ROW_NUM = 1) c
ON a.session_id = c.session_id
LEFT JOIN sesiones_con_compra d
ON a.session_id = d.session_id
GROUP BY ALL
 



 --------------------------------- QUERY NUEVA ------------------------------------


DECLARE v_fecha_inicio1 STRING 
DEFAULT REPLACE(CAST(CURRENT_DATE('America/Argentina/Buenos_Aires') - 2 AS STRING), "-", "");
DECLARE v_fecha_fin1 STRING
DEFAULT REPLACE(CAST(CURRENT_DATE('America/Argentina/Buenos_Aires') - 1 AS STRING), "-", "");

/*
WITH
base_de_datos AS (
SELECT DISTINCT
CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) AS fecha,
DATETIME_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS event_timestamp,
user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
event_name,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,        
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS component2,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS crm, 
ecommerce.transaction_id AS transaction_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio1 AND v_fecha_fin1
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND page_location NOT LIKE '%checkout/flow%'
AND page_location NOT LIKE '%checkout/portabilidad%'
AND page_location NOT LIKE '%flow/checkout%'
AND page_location NOT LIKE '%portabilidad/checkout%'
),
*/

WITH

base_de_datos AS (
SELECT DISTINCT
CAST(DATE_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS DATE) AS fecha,
DATETIME_SUB(TIMESTAMP_MICROS(event_timestamp), INTERVAL 3 HOUR) AS event_timestamp,
user_pseudo_id || CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING) AS session_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
event_name,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') AS element,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') AS component,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') AS action,        
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') AS component2,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS crm, 
ecommerce.transaction_id AS transaction_id
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20250627`
WHERE device.web_info.hostname = 'tienda.personal.com.ar'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/flow%'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%checkout/portabilidad%'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%flow/checkout%'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') NOT LIKE '%portabilidad/checkout%'
),

-- sesiones que llegaron a STEP 3
sesiones_step3 AS (
SELECT DISTINCT fecha, session_id
FROM base_de_datos
WHERE event_name = 'add_shipping_info'
AND crm = 'full'
),

-- Sesiones con personalización
sesiones_personalizadas AS (
SELECT DISTINCT
fecha,
session_id,
SPLIT(component, ' :: ')[OFFSET(1)] AS tipo_de_usuario
FROM base_de_datos
WHERE event_name = 'impression'
AND element LIKE '%se actualizaron los precios para el dni%'
AND page_location NOT LIKE '%checkout%'
AND page_location NOT LIKE '%cart%'
),

-- Sesiones con error en checkout (solo la última)
sesiones_con_error_en_checkout AS (
SELECT
fecha,
session_id,
event_timestamp,
error_reason || ' : ' || error_message AS error,
ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_timestamp DESC) AS row_num
FROM base_de_datos
WHERE event_name = 'error_web'
AND page_location LIKE '%checkout%'
AND error_reason IS NOT NULL
),

-- Sesiones con compras
sesiones_con_compra AS (
SELECT DISTINCT fecha, session_id, transaction_id
FROM base_de_datos
WHERE event_name = 'purchase'
AND transaction_id IS NOT NULL
AND transaction_id <> '(not set)'
),

-- Sesiones con impresiones de método de pago
impresiones_metodo_pago AS (
SELECT DISTINCT
fecha,
session_id,
element AS metodo_de_pago_imp
FROM base_de_datos
WHERE event_name = 'impression'
AND component = 'metodo de pago'
),

-- Sesiones con clicks en método de pago
clicks_metodo_pago AS (
SELECT DISTINCT 
fecha,
session_id,
component2 AS metodo_de_pago_click
FROM base_de_datos
WHERE event_name = 'form_interaction'
AND action = 'select'
AND component = 'metodo de pago'
)


SELECT
s.fecha AS fecha,
s.session_id AS session_id,
-- flags y valores de personalización / error / compra
MAX(IF(p.session_id IS NOT NULL, TRUE, FALSE)) AS sesion_personalizada,
MIN(IF(p.session_id IS NOT NULL, p.tipo_de_usuario, 'Z - sin identificar')) AS tipo_de_usuario_personalizado,
MAX(IF(e.session_id IS NOT NULL, TRUE, FALSE)) AS sesion_con_error,
MIN(IF(e.session_id IS NOT NULL, e.error, 'Z - sin error en STEP 3')) AS ultimo_error_step3,
MAX(IF(c.session_id IS NOT NULL, TRUE, FALSE)) AS compra,
MAX(IF(c.session_id IS NOT NULL, c.transaction_id, 'false')) AS transaction_id,
COUNT(DISTINCT IF(c.transaction_id IS NOT NULL, c.transaction_id, NULL))AS q_compras,
  -- flags y valores de método de pago
MAX(IF(imp.session_id IS NOT NULL, TRUE, FALSE)) AS tuvo_impresion_mp,
MIN(IF(imp.session_id IS NOT NULL, imp.metodo_de_pago_imp, 'false')) AS impresion_mp,
MAX(IF(clk.session_id IS NOT NULL, TRUE, FALSE)) AS tuvo_click_mp,
MIN(IF(clk.session_id IS NOT NULL, clk.metodo_de_pago_click, 'false')) AS click_mp
FROM sesiones_step3 s

LEFT JOIN sesiones_personalizadas p
ON s.session_id = p.session_id

LEFT JOIN 
(SELECT * FROM sesiones_con_error_en_checkout WHERE row_num = 1) e
ON s.session_id = e.session_id

LEFT JOIN sesiones_con_compra c
ON s.session_id = c.session_id

LEFT JOIN impresiones_metodo_pago imp
ON s.session_id = imp.session_id
 AND s.fecha = imp.fecha

LEFT JOIN clicks_metodo_pago clk
ON s.session_id = clk.session_id
AND s.fecha = clk.fecha

GROUP BY fecha, session_id
ORDER BY fecha, session_id;