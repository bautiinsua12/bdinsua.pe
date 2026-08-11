DECLARE v_fecha_inicio STRING DEFAULT '20251101'; 
DECLARE v_fecha_fin STRING DEFAULT '20260202';

CREATE OR REPLACE TABLE telecom-bq.TEMP_Bauti_e4.Ecommerce_Asistencia_Smarthome_2 AS (

WITH
SMARTHOME AS(
SELECT DISTINCT
PARSE_DATE('%Y%m%d', event_date) AS fecha,
DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), MONTH) AS mes,
CONCAT(event_date,user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location 
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%ici=smarthome_%'
),

TIENDA AS(
SELECT DISTINCT
PARSE_DATE('%Y%m%d', event_date) AS fecha,
DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), MONTH) AS mes,
CONCAT(event_date,user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
ecommerce.transaction_id AS transaction_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS flujo,
items.item_name AS producto
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`,
UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND ecommerce.transaction_id IS NOT NULL
AND ecommerce.transaction_id <> '(not set)'
)

SELECT DISTINCT
a.mes,
a.fecha,
a.page_location,
a.session_id,
b.transaction_id,
b.flujo,
b.producto
FROM SMARTHOME a
INNER JOIN TIENDA b
ON a.mes = b.mes
AND a.fecha = b.fecha
AND a.session_id = b.session_id
)





DECLARE yesterday_date DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY);
DECLARE yesterday_date3 DATE DEFAULT DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY);
DECLARE previous_date3 STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -3 DAY) AS STRING), '-', '');
DECLARE previous_date STRING DEFAULT REPLACE(CAST(DATE_ADD(CURRENT_DATE(), INTERVAL -1 DAY) AS STRING), '-', '');

DELETE FROM `telecom-bq.TEMP_Bauti_e4.Ecommerce_Asistencia_Smarthome_2`
WHERE Fecha >= yesterday_date3 AND Fecha <= yesterday_date;

INSERT INTO `telecom-bq.TEMP_Bauti_e4.Ecommerce_Asistencia_Smarthome_2`


WITH
SMARTHOME AS(
SELECT DISTINCT
PARSE_DATE('%Y%m%d', event_date) AS fecha,
DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), MONTH) AS mes,
CONCAT(event_date,user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location 
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') LIKE '%ici=smarthome_%'
),

TIENDA AS(
SELECT DISTINCT
PARSE_DATE('%Y%m%d', event_date) AS fecha,
DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), MONTH) AS mes,
CONCAT(event_date,user_pseudo_id,(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id')) AS session_id,
ecommerce.transaction_id AS transaction_id,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'crm') AS flujo,
items.item_name AS producto
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`,
UNNEST(items) AS items
WHERE _TABLE_SUFFIX BETWEEN previous_date3 AND previous_date
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND ecommerce.transaction_id IS NOT NULL
AND ecommerce.transaction_id <> '(not set)'
)

SELECT DISTINCT
a.mes,
a.fecha,
a.page_location,
b.transaction_id,
a.session_id,
b.flujo,
b.producto
FROM SMARTHOME a
INNER JOIN TIENDA b
ON a.mes = b.mes
AND a.fecha = b.fecha
AND a.session_id = b.session_id




