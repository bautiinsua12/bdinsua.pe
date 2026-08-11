-- Total de sesiones de Tienda Personal + flags de PERSONALIZACION, BUSCADOR, FILTROS y COMPRAS 
-- Datos desde mayo 2025 

DECLARE v_fecha_inicio STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -3 AS STRING), "-",""); 
DECLARE v_fecha_fin STRING DEFAULT REPLACE(CAST(CURRENT_DATE() -1 AS STRING), "-",""); 

DELETE FROM telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Personalizacion WHERE fecha BETWEEN CURRENT_DATE() -3 AND CURRENT_DATE() -1; 

INSERT INTO telecom-bq.TEMP_Bauti_e4.Ecommerce_Tienda_Analisis_Personalizacion 

WITH 
-- Total de sesiones en Tienda 
sesiones AS (  
SELECT  
PARSE_DATE("%Y%m%d", event_date) AS fecha,  
user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id  
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*` 
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin  
AND device.web_info.hostname = 'tienda.personal.com.ar'  
GROUP BY ALL  
), 

-- Sesiones personalizadas 
personalizaciones AS ( 
SELECT PARSE_DATE("%Y%m%d", event_date) AS fecha,
user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id, 
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`  
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin 
AND device.web_info.hostname = 'tienda.personal.com.ar' 
AND event_name = 'impression' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') LIKE '%se actualizaron los precios para el dni%' 
GROUP BY ALL ), 

-- Sesiones con búsqueda
busquedas AS ( 
SELECT PARSE_DATE("%Y%m%d", event_date) AS fecha, 
user_pseudo_id||(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id, 
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`  
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin 
AND device.web_info.hostname = 'tienda.personal.com.ar' 
AND event_name = 'ui_interaction' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'barra busqueda' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') = 'click' 
GROUP BY ALL ), 

-- Sesiones con filtro 
filtrado AS ( 
SELECT PARSE_DATE("%Y%m%d", event_date) AS fecha, 
user_pseudo_id || (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id, 
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`  
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin 
AND device.web_info.hostname = 'tienda.personal.com.ar' 
AND event_name = 'ui_interaction' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') = 'filtros' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component2') IS NOT NULL 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') NOT LIKE '%off%' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') NOT LIKE '%uncheck%' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') NOT LIKE '%precio minimo ::%' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') NOT LIKE '%precio maximo ::%' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') NOT LIKE '%aplica%' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') NOT LIKE '%off%' 
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') NOT LIKE '%uncheck%'
GROUP BY ALL ),

-- Sesiones con compra 
compras AS ( 
SELECT PARSE_DATE("%Y%m%d", event_date) AS fecha, 
user_pseudo_id||(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id, 
ecommerce.transaction_id AS transaction_id 
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*`, 
UNNEST(items) AS items 
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin 
AND device.web_info.hostname = 'tienda.personal.com.ar' 
AND event_name = 'purchase' 
AND ecommerce.transaction_id IS NOT NULL 
AND ecommerce.transaction_id <> '(not set)' 
AND items.item_category LIKE '%producto%' 
GROUP BY ALL )

SELECT DISTINCT a.fecha, 
COUNT(DISTINCT a.session_id) AS q_sesiones, 
IF(b.session_id IS NOT NULL, TRUE, FALSE) AS flag_personalizacion,
IF(c.session_id IS NOT NULL, TRUE, FALSE) AS flag_buscador, 
IF(d.session_id IS NOT NULL, TRUE, FALSE) AS flag_filtro, 
IF(e.session_id IS NOT NULL, TRUE, FALSE) AS flag_compra, 
COUNT(DISTINCT(IF(e.session_id IS NOT NULL, e.transaction_id, NULL))) AS q_compras 
FROM sesiones a 
LEFT JOIN personalizaciones b 
ON a.fecha = b.fecha 
AND a.session_id = b.session_id 
LEFT JOIN busquedas c 
ON a.fecha = c.fecha 
AND a.session_id = c.session_id 
LEFT JOIN filtrado d 
ON a.fecha = d.fecha 
AND a.session_id = d.session_id 
LEFT JOIN compras e 
ON a.fecha = e.fecha 
AND a.session_id = e.session_id 
GROUP BY ALL 
ORDER BY q_sesiones DESC