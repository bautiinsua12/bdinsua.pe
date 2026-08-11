

-- PASO1: CREAR LA TABLA CON LOS DATOS HISTORICOS SOBRE LA QUERY QUE SE VA A EJECUTAR

DECLARE v_fecha_inicio STRING DEFAULT '20250101'; 
DECLARE v_fecha_fin STRING DEFAULT '20250710'; 

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.'nombre_de_la_tabla' AS (
--- ACA IRIA LA QUERY QUE TENES QUE EJECUTAR
)



--- PASO2: CORRER LA QUERY PARA BORRAR E INSERTAR LOS DATOS NUEVOS

DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -3 AS STRING), "-",""); 
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -1 AS STRING), "-",""); 

DELETE FROM telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Errores_Pago  WHERE fecha BETWEEN CURRENT_DATE() -3 AND CURRENT_DATE() -1; 

INSERT INTO telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Errores_Pago 

---- INSERTE QUERY AQUI -----

--los from tienen que ser como en el ejemplo--
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin

--- PASO3: CAMBIAR AL PROYECTO PROD Y PROGRAMAR LA QUERY PARA QUE SE EJECUTE DIARIAMENTE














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